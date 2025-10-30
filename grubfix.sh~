#!/bin/bash

# grubfix.sh — Automated GRUB recovery for Garuda Linux with Btrfs

set -e

echo "🔧 Starting GRUB recovery process..."

# Step 1 — Unmount everything
echo "🧩 Unmounting /mnt and submounts..."
sudo umount -R /mnt || sudo umount -lf /mnt

# Step 2 — Btrfs check and repair
echo "⚙️ Running Btrfs check on /dev/sda2..."
sudo btrfs check /dev/sda2

read -p "Did the check report corruption? Proceed with repair? (y/N): " confirm
if [[ "$confirm" == "y" ]]; then
    echo "⚠️ Running Btrfs repair (only once)..."
    sudo btrfs check --repair /dev/sda2
fi

# Step 3 — Mount Btrfs root
echo "🧱 Mounting Btrfs root subvolume..."
if ! sudo mount -o subvol=@ /dev/sda2 /mnt; then
    echo "❌ Failed to mount subvol=@. Listing available subvolumes..."
    sudo btrfs subvolume list /dev/sda2
    read -p "Enter correct subvolume name (e.g., @root): " subvol
    sudo mount -o subvol=$subvol /dev/sda2 /mnt
fi

sudo mkdir -p /mnt/boot/efi
sudo mount /dev/sda1 /mnt/boot/efi

# Step 4 — Bind essential filesystems and chroot
echo "🧰 Binding system directories..."
for dir in dev proc sys run; do
    sudo mount --bind /$dir /mnt/$dir
done

echo "🔄 Entering chroot..."
sudo garuda-chroot /mnt

# Step 5 — Reinstall GRUB (inside chroot)
echo "🛠️ Reinstalling GRUB..."
sudo pacman -Syu grub shim
sudo grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
sudo grub-mkconfig -o /boot/grub/grub.cfg

echo "✅ GRUB reinstallation complete. Exiting chroot..."
exit

# Final cleanup
echo "🚪 Unmounting and rebooting..."
sudo umount -R /mnt
sudo reboot
