# Ubuntu VM NFS Mount Setup Guide

This guide explains how to mount the TrueNAS NFS share on your Ubuntu VM for Odoo backups.

## Prerequisites

- TrueNAS NFS share configured (see `TRUENAS_NFS_SETUP.md`)
- Ubuntu VM with network access to TrueNAS
- Root/sudo access on Ubuntu VM
- TrueNAS IP address and export path

## Step 1: Install NFS Client

```bash
sudo apt update
sudo apt install nfs-common -y
```

Verify installation:
```bash
dpkg -l | grep nfs-common
```

## Step 2: Create Mount Point

```bash
sudo mkdir -p /mnt/nfs-backup/odoo
```

## Step 3: Test Manual Mount

Before setting up automatic mounting, test the connection:

```bash
# Replace with your TrueNAS IP and export path
sudo mount -t nfs 192.168.1.50:/mnt/tank/odoo-backups /mnt/nfs-backup/odoo
```

Verify the mount:
```bash
df -h | grep nfs
mount | grep nfs
```

Test write access:
```bash
sudo touch /mnt/nfs-backup/odoo/test-file
ls -la /mnt/nfs-backup/odoo/
sudo rm /mnt/nfs-backup/odoo/test-file
```

If successful, unmount:
```bash
sudo umount /mnt/nfs-backup/odoo
```

## Step 4: Configure Automatic Mount with /etc/fstab

Edit the fstab file:
```bash
sudo nano /etc/fstab
```

Add the following line at the end (adjust IP and paths for your setup):
```
192.168.1.50:/mnt/tank/odoo-backups  /mnt/nfs-backup/odoo  nfs  defaults,_netdev,nofail,x-systemd.automount,x-systemd.mount-timeout=10  0  0
```

### Mount Options Explained:

- **defaults**: Use default mount options (rw, suid, dev, exec, auto, nouser, async)
- **_netdev**: Wait for network before mounting
- **nofail**: Don't fail boot if mount fails
- **x-systemd.automount**: Mount on first access (systemd)
- **x-systemd.mount-timeout=10**: Timeout after 10 seconds

### Alternative Options for Better Performance:

For better performance, use:
```
192.168.1.50:/mnt/tank/odoo-backups  /mnt/nfs-backup/odoo  nfs  rw,hard,intr,rsize=8192,wsize=8192,timeo=14,_netdev,nofail  0  0
```

Options explained:
- **rw**: Read-write access
- **hard**: Retry indefinitely on failure (vs soft)
- **intr**: Allow interruption of NFS calls
- **rsize=8192**: Read buffer size (8KB)
- **wsize=8192**: Write buffer size (8KB)
- **timeo=14**: Timeout value (1.4 seconds)

## Step 5: Test fstab Configuration

Before rebooting, test the fstab entry:

```bash
# Test mount all entries in fstab
sudo mount -a

# Verify mount
df -h | grep nfs
```

If there are errors, check:
```bash
sudo journalctl -xe | grep mount
```

## Step 6: Enable and Start Automount (systemd)

If using systemd automount:

```bash
sudo systemctl daemon-reload
sudo systemctl restart remote-fs.target
```

Verify the mount:
```bash
systemctl status mnt-nfs\\x2dbackup-odoo.mount
```

## Step 7: Verify Persistent Mount

Reboot the VM to ensure the mount persists:
```bash
sudo reboot
```

After reboot, verify:
```bash
df -h | grep nfs
ls -la /mnt/nfs-backup/odoo/
```

## Alternative: Using systemd Mount Unit

Instead of fstab, you can create a systemd mount unit:

Create file `/etc/systemd/system/mnt-nfs\x2dbackup-odoo.mount`:

```bash
sudo nano /etc/systemd/system/mnt-nfs\\x2dbackup-odoo.mount
```

Content:
```ini
[Unit]
Description=NFS Mount for Odoo Backups
Requires=network-online.target
After=network-online.target
Before=remote-fs.target

[Mount]
What=192.168.1.50:/mnt/tank/odoo-backups
Where=/mnt/nfs-backup/odoo
Type=nfs
Options=defaults,_netdev,nofail

[Install]
WantedBy=remote-fs.target
```

Enable and start:
```bash
sudo systemctl daemon-reload
sudo systemctl enable mnt-nfs\\x2dbackup-odoo.mount
sudo systemctl start mnt-nfs\\x2dbackup-odoo.mount
sudo systemctl status mnt-nfs\\x2dbackup-odoo.mount
```

## Troubleshooting

### Mount fails with "access denied"

Check TrueNAS NFS share settings:
- Verify authorized networks/hosts include your VM's IP
- Check maproot user/group settings
- Ensure "Read Only" is unchecked

### Mount fails with "no route to host"

Check network connectivity:
```bash
ping 192.168.1.50
telnet 192.168.1.50 2049
```

Check firewall on Ubuntu:
```bash
sudo ufw status
```

### Mount hangs or times out

- Increase timeout values in mount options
- Check TrueNAS NFS service is running
- Verify network stability

### Permission denied when writing files

Check mount options:
```bash
mount | grep nfs
```

Ensure mounted as read-write (rw), not read-only (ro)

Test with sudo:
```bash
sudo touch /mnt/nfs-backup/odoo/test
```

### Mount not persisting after reboot

Check fstab syntax:
```bash
sudo mount -a
```

Check systemd logs:
```bash
sudo journalctl -u mnt-nfs\\x2dbackup-odoo.mount
```

## Monitoring NFS Mount

### Check mount status:
```bash
mountpoint /mnt/nfs-backup/odoo
```

### View NFS statistics:
```bash
nfsstat -m
```

### Monitor NFS performance:
```bash
watch -n 1 nfsstat
```

### Check for stale mounts:
```bash
df -h
# If hangs, you have a stale mount
```

Fix stale mount:
```bash
sudo umount -f /mnt/nfs-backup/odoo
sudo umount -l /mnt/nfs-backup/odoo  # lazy unmount
```

## Security Considerations

1. **Network security**: Use a dedicated VLAN or private network for NFS traffic
2. **Firewall rules**: Only allow NFS traffic from trusted sources
3. **No root squash**: Be cautious with maproot settings on TrueNAS
4. **Encryption**: Consider using NFSv4 with Kerberos for sensitive data
5. **Monitoring**: Set up alerts for mount failures

## Performance Tips

1. **Use NFSv4**: Generally faster and more secure than NFSv3
2. **Adjust buffer sizes**: Tune rsize/wsize based on your network (try 32768 or 65536)
3. **Use hard mounts**: Prevents data corruption but may hang on network issues
4. **Enable async**: Faster but less safe (use for non-critical data)
5. **Jumbo frames**: Enable if your network supports MTU 9000

## Testing NFS Performance

Test write speed:
```bash
dd if=/dev/zero of=/mnt/nfs-backup/odoo/testfile bs=1M count=1024
```

Test read speed:
```bash
dd if=/mnt/nfs-backup/odoo/testfile of=/dev/null bs=1M
```

Clean up:
```bash
rm /mnt/nfs-backup/odoo/testfile
```

## Backup Mount Verification Script

Create a script to verify mount before backup:

```bash
#!/bin/bash
if ! mountpoint -q /mnt/nfs-backup/odoo; then
    echo "NFS mount not available, attempting to mount..."
    mount /mnt/nfs-backup/odoo
    if [ $? -ne 0 ]; then
        echo "Failed to mount NFS share"
        exit 1
    fi
fi
echo "NFS mount verified"
```

This check is already included in the backup script.
