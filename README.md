# PshTop

PshTop is a PowerShell system monitor inspired by Linux's `htop`. It displays live CPU (per-core or total), RAM, GPU (if available), disk usage, and top processes, all in the terminal.

## Features

- Total or per-core CPU usage with visual bars
- Live RAM usage with bar
- GPU utilization and VRAM (on Windows with registry key)
- Disk usage summary
- Top processes sorted by CPU usage with color coding
- Lightweight single-file module

## Quick Start

1. Clone or download the repository
2. Right click in folder and choose

   ```
   Open in Terminal
   ```

   ![Start PshTop](./screenshots/openterminal.png)

3. Navigate to the folder and run:
   ```powershell
   Import-Module ./PshTop.psm1
   Start-PshTop
   ```

## Usage

```powershell
Start-PshTop [Options]
```

### Options

| Option                  | Description                                      |
| ----------------------- | ------------------------------------------------ |
| `-RefreshSeconds <int>` | Update interval in seconds (default: 2)          |
| `-MaxProcesses <int>`   | Number of top processes to display (default: 10) |
| `-Filler <char>`        | Character for progress bars (default: `#`)       |
| `-Empty <char>`         | Empty space character for bars (default: `-`)    |
| `-PerCore`              | Show per-core CPU usage instead of total         |
| `-Ram`                  | Display RAM usage bar                            |
| `-GPU`                  | Show GPU usage and VRAM (if available)           |
| `-Disk`                 | Show disk usage per drive                        |
| `-Help`                 | Display help message                             |

### Quick Start Examples

```powershell
Start-PshTop
Start-PshTop -Help
Start-PshTop -PerCore -Ram
Start-PshTop -GPU -Disk -MaxProcesses 15
Start-PshTop -PerCore -Ram -MaxProcesses 15 -RefreshSeconds 3
Start-PshTop -Filler '+' -RefreshSeconds 1
```

**Default output:**

```powershell
Start-PshTop
```

![Default](./screenshots/default.png)

**Per-core CPU:**

```powershell
Start-PshTop -PerCore
```

![Per-core](./screenshots/percore.png)

**RAM usage:**

```powershell
Start-PshTop -Ram
```

![RAM](./screenshots/ram.png)

**GPU usage:**

```powershell
Start-PshTop -GPU
```

![GPU](./screenshots/gpu.png)

**Disk usage:**

```powershell
Start-PshTop -Disk
```

![Disk](./screenshots/disk.png)

**Custom filler character:**

```powershell
Start-PshTop -Filler "$"
```

![Custom filler](./screenshots/filler.png)

**All flags enabled:**

```powershell
Start-PshTop -PerCore -GPU -Ram -Disk -MaxProcess 5
```

![All flags](./screenshots/ex-all-flag.png)

## Controls

- Press **Q** to quit

## Notes

- Requires PowerShell 7.5+
- Uses CIM and performance counters; may need admin rights
- `-GPU` flag adds 2-3 seconds lag due to counter sampling
- Window size must be at least 75×38 when all flags enabled
- On first run, script may take a second to load counters

## License

MIT (see `LICENSE.txt`)
