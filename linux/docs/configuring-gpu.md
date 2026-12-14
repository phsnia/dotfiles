# Configuring the GPU (Intel + NVIDIA laptop)

Hybrid graphics setup for Arch Linux with sway and mango. The compositor runs
on the Intel GPU only. The NVIDIA GPU stays free for compute and hardware video
encoding (NVENC), for example in OBS.

Tested on an Intel Alder Lake-P (i915) with an RTX 3050 Mobile (GA107M).
Adjust the PCI addresses in section 4 for other machines.

## 1. Why this layout

- The laptop panel and HDMI are wired to the Intel GPU. Only one DisplayPort
  connector is on the NVIDIA GPU. Check with `ls /sys/class/drm/`.
- With the open-source `nouveau` driver, sway logged GPU channel errors and
  later crashed (`wl_client_destroy` segfault) while OBS was open. After
  switching to the proprietary driver, sway should not touch the NVIDIA GPU at
  all.
- Sway on NVIDIA would render on NVIDIA and copy every frame to Intel for
  display. That costs battery and latency, so it is not used here.

## 2. Install the NVIDIA driver

```bash
sudo pacman -S --needed nvidia-open nvidia-utils egl-wayland
```

- `nvidia-open` is the prebuilt module for the stock `linux` kernel. For other
  kernels use `nvidia-open-dkms`. It supports Turing and newer cards.
- `nvidia-utils` also installs a modprobe rule that blacklists `nouveau`.
- These packages are listed in the `drivers` stage of
  [`arch/packages.txt`](../arch/packages.txt).

Reboot, then verify:

```bash
nvidia-smi
cat /sys/module/nvidia_drm/parameters/modeset
lsmod | grep -E '^(nouveau|nvidia)'
```

Expect the GPU name in `nvidia-smi`, `Y` for `modeset`, and no `nouveau` line.
If `modeset` prints `N`, add `nvidia-drm.modeset=1` to the kernel command line.

## 3. Find the PCI address of each GPU

```bash
lspci | grep -E 'VGA|3D'
ls -l /dev/dri/by-path/
```

On this machine Intel is `0000:00:02.0` and NVIDIA is `0000:01:00.0`.

The numbers in `/dev/dri/card0`, `card1`, `renderD128` and `renderD129` can
swap between boots, so never hard-code them. The `by-path` names are stable.

Check which node belongs to which driver:

```bash
for c in /sys/class/drm/card[0-9] /sys/class/drm/renderD*; do
  echo "$(basename $c) -> $(basename $(readlink -f $c/device/driver))"
done
```

## 4. Run sway and mango on Intel only

Add to `~/.bash_profile`, which is read before the compositor starts under `ly`:

```bash
export SWAY_UNSUPPORTED_GPU=true
# by-path names contain ':' (the list separator), so resolve them to /dev/dri/cardN
export WLR_DRM_DEVICES=$(readlink -f /dev/dri/by-path/pci-0000:00:02.0-card)
```

- `WLR_DRM_DEVICES` is read once when the compositor starts. Setting it in a
  terminal inside a running session does nothing. Log out and in again.
- It is a colon-separated list, and the `by-path` names contain colons. Passing
  them directly breaks the list. Resolve them with `readlink -f` as above.
- `SWAY_UNSUPPORTED_GPU=true` only hides the red "Proprietary GPU drivers are
  not supported" banner. Sway shows it whenever the NVIDIA driver is loaded.
- Mango uses wlroots too and reads the same variable.

To use both GPUs with Intel as primary, list the Intel card first, separated by
a colon, for example `"$_intel:$_nvidia"`. This lets the compositor open the
NVIDIA GPU, which is what the crash happened on, so only do it if you need it.

### Verify

After logging in again:

```bash
tr '\0' '\n' < /proc/$(pgrep -xo sway)/environ | grep WLR
ls -l /proc/$(pgrep -xo sway)/fd | grep -o '/dev/dri/[a-zA-Z0-9]*' | sort | uniq -c
nvidia-smi
```

Expect one `WLR_DRM_DEVICES` path, only Intel nodes in the second command, and
no `sway` in the `nvidia-smi` process list. One stray descriptor on the NVIDIA
render node can appear and is harmless.

If the screen stays black at login, switch to a TTY (`Ctrl+Alt+F3`) and remove
the `WLR_DRM_DEVICES` line.

## 5. OBS with NVENC

The Flatpak build (`com.obsproject.Studio`) lists the NVIDIA NVENC H.264 and
HEVC encoders and renders on the Intel GPU, so no offload variables are needed.

Select the encoder in OBS under Settings → Output.

Screen capture needs `xdg-desktop-portal-wlr`. If OBS reports
`No capture sources available`, the portal failed at login (it started before
the compositor and hit systemd's restart limit):

```bash
systemctl --user reset-failed xdg-desktop-portal-wlr
systemctl --user restart xdg-desktop-portal-wlr
```

`dots/sway/config` and `dots/mango/autostart.sh` run these two commands after
importing the session environment.

## 6. Browser lag on Wayland

Brave's GPU process opens the NVIDIA render node as well as the Intel one, even
when sway uses only Intel. Check with `brave://gpu` (look at `GL_RENDERER` and
"Graphics Feature Status") and with:

```bash
ls -l /proc/<gpu-process-pid>/fd | grep -o '/dev/dri/[a-zA-Z0-9]*' | sort | uniq -c
```

Starting the browser with the NVIDIA drivers hidden is one thing to try. This
has not been confirmed to fix the lag:

```bash
__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json \
VK_DRIVER_FILES=/usr/share/vulkan/icd.d/intel_icd.json \
brave
```

This does not affect NVENC in OBS, which uses CUDA, not EGL.

## Troubleshooting

| Symptom | Check |
| ------- | ----- |
| `nvidia-smi` cannot reach the driver | Reboot after installing. `lsmod` should show `nvidia`, not `nouveau`. |
| `/sys/module/nvidia_drm/parameters/modeset` missing | The `nvidia_drm` module is not loaded. Same fix as above. |
| Sway still listed in `nvidia-smi` | `WLR_DRM_DEVICES` was not set before sway started. Log out and in. |
| Black screen after login | Remove the `WLR_DRM_DEVICES` line from a TTY. |
| Wrong GPU after a reboot | You hard-coded `/dev/dri/cardN`. Use the `by-path` names. |
| Red banner at the top | Set `SWAY_UNSUPPORTED_GPU=true`. |
