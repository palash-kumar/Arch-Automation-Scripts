#!/bin/bash

# grubfix.sh — Robust GRUB recovery for Garuda Linux with Btrfs

set -e

echo "🔧 Starting GRUB recovery process..."

# Step 1 — Unmount everything (only if mounted)
if mountpoint -q /mnt; then
    echo "🧩 Unmounting /mnt and submounts..."
    sudo umount -R /mnt || sudo umount -lf /mnt
else
    echo "ℹ️ /mnt is not mounted — skipping unmount."
fi

# Step 2 — Btrfs check and optional repair
echo "⚙️ Running Btrfs check on /dev/sda2..."
if sudo btrfs check /dev/sda2; then
    read -p "Did the check report corruption? Proceed with repair? (y/N): " confirm
    if [[ "$confirm" == "y" ]]; then
        echo "⚠️ Running Btrfs repair (only once)..."
        sudo btrfs check --repair /dev/sda2
    fi
else
    echo "❌ Btrfs check failed — skipping repair and continuing."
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

# Step 4 — Bind essential filesystems
echo "🧰 Binding system directories..."
for dir in dev proc sys run; do
    sudo mount --bind /$dir /mnt/$dir
done

# Step 5 — Reinstall GRUB inside chroot
echo "🔄 Entering chroot to reinstall GRUB..."
sudo garuda-chroot /mnt /bin/bash <<'EOF'
echo "🛠️ Reinstalling GRUB..."
pacman -Syu --noconfirm grub shim
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg
echo "✅ GRUB reinstallation complete inside chroot."
EOF

# Final cleanup
echo "🚪 Exiting chroot and unmounting..."
sudo umount -R /mnt

read -p "🔁 Ready to reboot? (y/N): " reboot_confirm
if [[ "$reboot_confirm" == "y" ]]; then
    echo "🔄 Rebooting now..."
    sudo reboot
else
    echo "🛑 Reboot skipped. You may reboot manually later."
fi
