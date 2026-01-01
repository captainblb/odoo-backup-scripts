# TrueNAS NFS Share Setup Guide

This guide walks you through creating an NFS share in TrueNAS for Odoo backups using the web UI.

## Prerequisites

- TrueNAS system with available storage
- Network connectivity between TrueNAS and Ubuntu VM
- Administrative access to TrueNAS web UI

## Step 1: Create a Dataset for Backups

1. Log in to the TrueNAS web UI
2. Navigate to **Storage** → **Pools**
3. Click on your pool name to expand it
4. Click the **⋮** (three dots) menu next to your pool
5. Select **Add Dataset**
6. Configure the dataset:
   - **Name**: `odoo-backups` (or your preferred name)
   - **Share Type**: `Generic` (or `NFS` if available)
   - **Case Sensitivity**: `Sensitive` (recommended for Linux)
   - **Compression**: `LZ4` (recommended to save space)
   - **Quota**: Set if desired (e.g., 500 GiB)
7. Click **Save**

## Step 2: Set Dataset Permissions

1. In the **Storage** → **Pools** view, find your new dataset
2. Click the **⋮** menu next to `odoo-backups`
3. Select **Edit Permissions**
4. Configure permissions:
   - **Owner (user)**: `root` or create a dedicated user
   - **Owner (group)**: `root` or create a dedicated group
   - **Access Mode**: 
     - Owner: `Read`, `Write`, `Execute`
     - Group: `Read`, `Execute`
     - Other: (none)
   - Or use numeric: `755` or `750`
5. Check **Apply permissions recursively** if needed
6. Click **Save**

## Step 3: Create NFS Share

1. Navigate to **Sharing** → **Unix Shares (NFS)**
2. Click **Add** (or **+ Add** button)
3. Configure the NFS share:
   - **Path**: Click **Browse** and select `/mnt/[pool-name]/odoo-backups`
   - **Description**: `Odoo Backup Storage`
   - Click **Submit**

## Step 4: Configure NFS Share Settings

After creating the share, click **Edit** on the newly created share to configure advanced settings:

### Basic Settings
- **Enabled**: Check this box
- **All dirs**: Check (allows mounting subdirectories)
- **Quiet**: Check (reduces logging)

### Access Settings
- **Maproot User**: `root`
- **Maproot Group**: `root`
- **Authorized Networks**: Enter your Ubuntu VM's IP address or network
  - Single IP: `192.168.1.100/32`
  - Subnet: `192.168.1.0/24`
- **Authorized Hosts**: (optional) Enter Ubuntu VM hostname

### Advanced Options
- **Read Only**: Uncheck (we need write access)
- **Security**: Leave empty or select `sys` (default)

Click **Save**

## Step 5: Enable NFS Service

1. Navigate to **Services**
2. Find **NFS** in the service list
3. If not running, click the toggle to **Start** the service
4. Click the **⚙** (gear icon) next to NFS
5. Configure NFS service settings:
   - **Number of servers**: `4` (or more for better performance)
   - **Enable NFSv4**: Check (recommended)
   - **NFSv3 ownership model for NFSv4**: Uncheck (unless needed)
   - **Require Kerberos for NFSv4**: Uncheck (unless using Kerberos)
   - **Serve UDP NFS clients**: Uncheck (TCP is preferred)
   - **Support >16 groups**: Check if needed
6. Click **Save**
7. Check **Start Automatically** to ensure NFS starts on boot

## Step 6: Verify NFS Export

1. SSH into your TrueNAS system (or use the Shell from web UI)
2. Run the following command to verify the export:
   ```bash
   showmount -e localhost
   ```
3. You should see your export listed:
   ```
   Export list for localhost:
   /mnt/[pool-name]/odoo-backups 192.168.1.100
   ```

## Step 7: Test from Ubuntu VM

From your Ubuntu VM, test the NFS mount:

```bash
# Install NFS client if not already installed
sudo apt update
sudo apt install nfs-common

# Create a test mount point
sudo mkdir -p /mnt/test-nfs

# Test mount (replace with your TrueNAS IP)
sudo mount -t nfs 192.168.1.50:/mnt/tank/odoo-backups /mnt/test-nfs

# Verify mount
df -h | grep nfs

# Test write access
sudo touch /mnt/test-nfs/test-file
ls -la /mnt/test-nfs/

# Unmount test
sudo umount /mnt/test-nfs
```

## Troubleshooting

### Cannot mount NFS share

**Check firewall on TrueNAS:**
- Navigate to **Network** → **Firewall** (if available)
- Ensure NFS ports are allowed (TCP/UDP 2049, 111, 20048)

**Verify NFS service is running:**
```bash
service nfs status
```

**Check exports:**
```bash
cat /etc/exports
```

### Permission denied when writing

**Check dataset permissions:**
- Ensure the dataset has appropriate permissions (755 or 750)
- Verify maproot user/group settings in NFS share

**Check NFS export options:**
- Ensure "Read Only" is unchecked
- Verify maproot settings

### Network connectivity issues

**Test connectivity from Ubuntu VM:**
```bash
# Ping TrueNAS
ping 192.168.1.50

# Check if NFS port is accessible
nc -zv 192.168.1.50 2049
```

## Security Recommendations

1. **Use specific IP restrictions**: Only allow your Ubuntu VM's IP
2. **Use a dedicated network**: Consider a separate VLAN for backup traffic
3. **Enable NFSv4**: More secure than NFSv3
4. **Regular monitoring**: Check TrueNAS logs for unauthorized access attempts
5. **Firewall rules**: Restrict NFS access at the network level

## Performance Tuning

For better backup performance:

1. **Enable async writes** (in NFS share advanced options)
2. **Increase NFS server threads** (in NFS service settings)
3. **Use jumbo frames** if your network supports it (MTU 9000)
4. **Enable compression** on the dataset (LZ4 is fast and effective)

## Notes

- The path format in TrueNAS is: `/mnt/[pool-name]/[dataset-name]`
- NFS exports are automatically managed by TrueNAS
- Changes to NFS shares may require restarting the NFS service
- Monitor disk space usage regularly to avoid running out of space
