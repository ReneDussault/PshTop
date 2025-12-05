# PshTop - htop-like system monitor for powershell

# helper function to make the bars
function Show-Bar {
    <#
    Helps drawing our usage bars.

    - gets a number on 100, ex: 5/100 (probably something closer to 5.275893624)
    - then we transform that number to a proportion of the width, 20 .. in this case 1/20
    - then we calculate how many characters (filler and empty) are drawn, 
    - multiply our filler by the $filled value
    - the right side is calculated by removing filled from width then multiply by $empty
    - in this case (5% usage) would be [#-------------------]
    - in other words, simple string concatenation
    #>
    param(
        [double]$percent,   # this is a number calculated before the call, and passed tot he function, has to be /100.. gets rounded later
        [int]$width = 20,   # the number of "columns" or characters a bar can contain. 20 seemed like a good choice
        $filler = "#",      # the character used by default to draw the usage in the bar
        $empty = "-"        # the character used by default to draw the left over "empty" side of the bar
    )
    $filled = [math]::Round($percent / 100 * $width) # converting our data to a ratio of the width
    return ($filler * $filled) + ($empty * ($width - $filled)) # simple concatenation of $filler and $empty
}


# helper function for help flag, it just prints a huge comment
# can also be called directly in the terminal with Show-Help
function Show-Help {
    <#
    Does not take parameters.
    Print the help string.
    #>
    Write-Host "
        PshTop - PowerShell System Monitor
        ===================================

        USAGE:
        Start-PshTop [parameters]

        PARAMETERS:
        -RefreshSeconds <int>                               Update interval in seconds (default: 2)
        -MaxProcesses <int>                                 Number of processes to display (default: 10)
        -Filler <char>                                      Character for progress bars (default: #)
        -Empty <char>                                       Empty character for progress bars (default: -)
        -GPU                                                Show gpu usage and vram usage (if registry key available for vram)
        -PerCores                                           Show individual CPU cores instead of total
        -RamBar                                             Display RAM usage bar
        -Help                                               Show this help message

        EXAMPLES:
        Show-Help                                           Shows this help message
        Start-PshTop -Help                                  Also shows this help message
        Start-PshTop                                        Basic usage with defaults
        Start-PshTop -PerCores -RamBar                      Show CPU cores and RAM bar
        Start-PshTop -Filler '+' -RefreshSeconds 1          Custom bar char, fast refresh
        Start-PshTop -Empty 'x' -RefreshSeconds 1           Custom bar char, fast refresh
        Start-PshTop -MaxProcesses 20                       Show more processes
        Start-PshTop -GPU                                   Show gpu usage and vram usage (if registry key available for vram)

        NOTES: 
        For -Filler and -Empty, some characters can be passed without quotes, to prevent errors, always use quotes
        For -GPU, expect a lag of 2-3 seconds when called, the Get-Counter for GPU stats is taxing on the system
        On the first call, the script might seem frozen, but some time is needed to load the proper modules, be patient.
        Uses CIM and performance counters, could need admin rights on some PCs


        CONTROLS:
        Press 'Q' to quit while running
        "
}


# small helper function to get our window width and heigth
function Get-WindowSize {
    <#
    Does not take parameters.
    Gets terminal size data/information

    - makes a simple call to the host terminal to grab width and height and returns them
    - needs to be unpacked in 2 variables when used
    - if directly called by the user in the terminal with Get-WindowSize, 
      returns width on first line and height on a second line
    #>
    return $host.UI.RawUI.WindowSize.Width, $host.UI.RawUI.WindowSize.Height
}


# helper function for window size, we need a minimum of 38 rows (for 24 cores) if 4 flags (this will change, soon™)
# need to find a way to do this dynamically, need 75 width
# update: this is now fixed and works as i want it to work.
function Test-WindowSize {
    <#
    Checks the terminal size.

    - compares width and height with the minimum size needed to display
      when -PerCore, -GPU, -Ram, and -Disk are all ON.
    - if the window is too small, the user gets trapped into a while loop, 
      it shows a red warning and waits until you resize the window.
    #>

    param(
        [int]$Height = 18
    )

    # unpacking the return values. will be used to compare to the calculated height values of every flag active.
    $windowWidth, $windowHeight = Get-WindowSize
    if ($windowWidth -lt 75 -or $windowHeight -lt $Height) {
        
        # forcing the screen to display our 3 messages in red, will get out if windowheight is 38 or width -ge 75
        while ($windowWidth -lt 75 -or $windowHeight -lt $Height ) {
            # getting window height to check if enough lines to print when all flags are ON
            Clear-Host  # clearing the screen
            Write-Host "You need at least a window size of widht:75, height:$height." -ForegroundColor Red
            Write-Host "Current window size: width:$windowWidth, height:$windowHeight " -ForegroundColor Red
            Write-Host "Pausing for half a second then clearing screen to reset drawing." -ForegroundColor Red
            Start-Sleep .5
            Clear-Host  # clearing the screen
            $windowWidth, $windowHeight = Get-WindowSize # trying to catch a resize of the terminal, to exit the while loop
        }
    }
}



# checking if on windows, for registry keys, for total vram
if ($IsWindows) {
    $registry = $true
}
else {
    $registry = $false
}


# main function that displays CPU usage, RAM usage and running processes (gpu soon)
# used the help string in the Show-Help function to make synopsis
function Start-PshTop {
    <#
    .SYNOPSIS
    Main function for PshTop. 
    Draws a live system monitor in the terminal.
    All params are optional. Defaults are used if no params set.

    .DESCRIPTION
    When calling this function, it will get data/info from various system components.
    It uses Get-Counter and Get-CimInstance. 
    These data are used and refreshed in the main loop.
    Various parameters can be used to modify the behaviour.

    .PARAMETER RefreshSeconds
    How often to update the display/terminal.
    Takes an integer, number of seconds.

    .PARAMETER MaxProcesses
    How many processes to show in the process list.
    Takes an integer, number of processes.

    .PARAMETER Filler
    The user can choose what character is used when printing the usage bars.
    Takes a string with a single character in it, surrounded by quotes ex."%"

    .PARAMETER Empty
    The user can choose what character is used when printing the empty space for the usage bars.
    Takes a string with a single character in it, surrounded by quotes ex."*"

    .PARAMETER PerCore
    Flag that shows every core usage instead of total CPU usage.

    .PARAMETER GPU
    Flag thats shows GPU usage, including vram if the script can find the appropriate registry key.

    .PARAMETER Ram
    Flag that shows memory (ram) usage.

    .PARAMETER Disk
    Flag that shows disk (partition) information, like disk letter, used space, free space, and total disk size.
    
    .PARAMETER Help
    Flag that prints the help section and returns.

    .EXAMPLE
    Start-PshTop -Help                                  Shows the help message
    Start-PshTop                                        Basic usage with defaults
    Start-PshTop -PerCores -Ram                         Show CPU cores and RAM bar
    Start-PshTop -Filler '+' -RefreshSeconds 1          Custom usage bar char, fast refresh
    Start-PshTop -Empty 'x' -RefreshSeconds 1           Custom empty space bar char, fast refresh
    Start-PshTop -MaxProcesses 20                       Show more processes
    Start-PshTop -GPU                                   Show gpu usage and vram usage (if registry key available for vram)

    .NOTES
    - If -PerCore, -GPU, -Ram, and -Disk are all ON, the window should be at least 75x38 (will find a better way soon™)
    - Uses CIM and performance counters, could need admin rights on some PCs
    #>

    param(
        $RefreshSeconds = 2,        # how often to update the display (in seconds) can be as low as 1 without -GPU.. with -GPU, 3 or 4 seconds is necessary to generate the data
        $MaxProcesses = 10,         # how many processes to show in the list
        [string]$Filler = "#",      # the (1) character that fills the bar, when called use double quotes
        [string]$Empty = "-",       # the (1) character that fills the rest of the bar, when called use double quotes
        [switch]$PerCore,           # show logical cores instead of overall CPU usage
        [switch]$GPU,               # show GPU usage bar
        [switch]$Ram,               # show RAM usage bar
        [switch]$Disk,              # displays disks (and partitions)
        [switch]$Help               # displays how to use the module with or without flags
    )

    # check for help flag
    if ($Help) {
        Show-Help
        return
    }

    
    # try-catch for $Filler and $Empty, detects legnth, both params need to be 1 character long
    try {
        # validate custom filler or empty character lenght, otherwise it throws off all of our calculations for Show-Bars
        if ($filler.Length -ne 1) {
            throw "Error: Filler param needs to be length of 1"
        }

        # validate custom filler or empty character lenght, otherwise it throws off all of our calculations for Show-Bars
        if ($Empty.Length -ne 1) {
            throw "Error: Empty param needs to be length of 1"
        }
    }
    catch {
        Write-Host $_ -ForegroundColor Red
        return
    }

    # get the CPU name for display
    $cpuName = (Get-CimInstance Win32_Processor -Property Name).Name
    # and get gpu name for display
    $gpuName = (Get-CimInstance Win32_VideoController).Name

    # validate and get the param name and value that failed (for the 2 int params)
    if ($RefreshSeconds -isnot [int]) {
        $badParam = "RefreshSeconds"
        $badValue = $RefreshSeconds
        Write-Host "Error: $badParam must be an integer. You provided: '$badValue'" -ForegroundColor Red
        Write-Host "Example: Start-PshTop -RefreshSeconds 3 -MaxProcesses 15" -ForegroundColor Cyan
        return
    }
    elseif ($MaxProcesses -isnot [int]) {
        $badParam = "MaxProcesses"
        $badValue = $MaxProcesses
        Write-Host "Error: $badParam must be an integer. You provided: '$badValue'" -ForegroundColor Red
        Write-Host "Example: Start-PshTop -RefreshSeconds 3 -MaxProcesses 15" -ForegroundColor Cyan
        return
    }

    Clear-Host  # clear the screen before we start

    [Console]::CursorVisible = $false  # hide the blinking cursor so display looks cleaner

    # initialize an empty array so we can calculate usage percentages
    # has to be outside the main loop, or we keep resetting it to being empty
    $prevCpuTimes = @{}

    # find out how many CPU cores this computer has
    $coreCount = (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
    
    # divide by 2 for height check +1 for header and +1 for blank line padding, Test-WindowSize. only for -PerCore
    if ($PerCore) {
        $coreCheck = ($coreCount / 2) + 1 + 1
    }
    else {
        $coreCheck = 1 + 1 + 1
    }

    # number of drives, plus header and padding
    if ($Disk) {
        $diskCheck = (Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3").count + 1 + 1
    }
    else {
        $diskCheck = 0
    }
    
    # getting disks info, doing math for GB
    $diskData = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | Select-Object DeviceID,
    @{Name = "UsedGB"; Expression = { [math]::Round((($_.Size - $_.FreeSpace) / 1GB), 2) } },
    @{Name = "FreeGB"; Expression = { [math]::Round(($_.FreeSpace / 1GB), 2) } },
    @{Name = "TotalGB"; Expression = { [math]::Round(($_.Size / 1GB), 2) } }

    # taking these outside main loop, static data
    # getting total vram from the registry, cant find any other way
    # checking if on windows, need registry
    if ($GPU) {
        if ($registry) {
            # terminal rows needed to display GPU info, with header plus padding..
            $gpuCheck = 2 + 1 + 1

            $getVramTotal = (
                Get-ItemProperty -Path "HKLM:\SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*" `
                    -Name HardwareInformation.qwMemorySize -ErrorAction SilentlyContinue
            )."HardwareInformation.qwMemorySize"
            # rounding for GB
            $totalVram = [math]::round($getVramTotal / 1GB)
        }
        else {
            # same but no vram info.
            $gpuCheck = 1 + 1 + 1
        }
    }
    else {
        $gpuCheck = 0
    }


    # terminal rows needed to display ram info, with header plus padding..
    if ($Ram) {
        $ramCheck = 1 + 1 + 1
    }

    # terminal rows needed to display processes info, with header and padding..
    $processCheck = $MaxProcesses + 1 + 1

    # blank lines, top and bottom padding plus q to quit line
    $blankCheck = 2 + 1

    # total rows needed
    $totalRows = $coreCheck + $gpuCheck + $ramCheck + $diskCheck + $processCheck + $blankCheck
    
    # main loop that runs until user presses Q to quit
    while ($true) {
        Write-Host "$([char]27)[H"  # move cursor to top without clearing screen (no flicker, unlike Clear-Host)

        # get all system data for CPU and memory
        $cpuData = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor
        $os = Get-CimInstance Win32_OperatingSystem

        # calculate memory usage in gigabytes
        $totalMem = [math]::Round($os.TotalVisibleMemorySize / 1MB)
        $usedMem = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        $memPercent = [math]::Round(($usedMem / $totalMem) * 100, 1)

        if ($PerCore) {
            # show CPU usage for each core, 2 cores per line to save space
            # filter out _Total, sort by core index (0, 1, 2 etc)
            $cores = $cpuData | 
            Where-Object Name -ne "_Total" | 
            Sort-Object { [int]$_.Name }
            
            # print the cpuName
            Write-Host $cpuName

            # increment by 2 in the for loop to pair up cores on the same display line
            for ($i = 0; $i -lt $cores.Count; $i += 2) {
                $left = $cores[$i]

                # create a visual bar using custom filler character
                $leftBar = Show-Bar $left.PercentProcessorTime -filler $Filler -empty $Empty

                # left side of the line (first core index in the pair)
                $line = "CPU{0,-2}: [{1}] {2,5:N1}%" -f $left.Name, $leftBar, $left.PercentProcessorTime
                    
                # if there's another core to pair with, add it to the same line
                # core 0 with core 1, core 2 with core 3, core 4 with core 5 etc..
                # that's why we increment by 2 in the for loop
                if (($i + 1) -lt $cores.Count) {
                    $right = $cores[$i + 1]
                    $rightBar = Show-Bar $right.PercentProcessorTime -filler $Filler -empty $Empty
                    $line += "   CPU{0,-2}: [{1}] {2,5:N1}%" -f $right.Name, $rightBar, $right.PercentProcessorTime
                }
                Write-Host $line -ForegroundColor Green
            }
            Write-Host # adds newline for proper spacing
        }
        else {
            # only show total CPU usage, default
            $totalCpu = ($cpuData | Where-Object Name -eq "_Total").PercentProcessorTime

            # total CPU usage bar
            $cpuBar = Show-Bar $totalCpu -filler $Filler -empty $Empty
            
            # print the cpuName
            Write-Host $cpuName
            Write-Host "CPU  : [$cpuBar] $($totalCpu.ToString('N1'))%" -ForegroundColor Green
            Write-Host # adds newline for proper spacing
        }

        # if gpu flag is set, show GPU
        if ($GPU) {

            # tried this function outside the main loop, to prevent long load time, doesnt work.
            # at least now it only lags when it's called with the flag. 
            # update:this used to be 2 different calls to Get-Counter and was SLOW..
            # it now makes a single call for both samples
            function Get-GpuData {
                # array with counter strings needed for GPU data
                $counters = @(
                    "\GPU Engine(*)\Utilization Percentage"
                    "\GPU Adapter Memory(*)\Dedicated Usage"
                )

                # setting -erroraction to silentlycontinue, edge case if user opens or close an app while running, will print error
                $results = Get-Counter $counters -ErrorAction SilentlyContinue
                $samples = $results.CounterSamples

                # filtering out GPU engine utilization from the list
                $gpuData = $samples | Where-Object { $_.Path -like "*GPU Engine*" }
                
                # making sure we are on windows for anything related to vram.
                if ($registry) {
                    # look for the dedicated memory instance that actually reports usage
                    # more than 1 gpu can show up, only one reports a value greater than 0 (anything else isnt needed)
                    $vramSample = $samples | 
                    Where-Object { $_.Path -like "*Dedicated Usage*" -and $_.CookedValue -gt 0 } | 
                    Select-Object -First 1
                    
                    # converting to gigabytes for output
                    $usedVram = $vramSample.CookedValue / 1GB
                    return $usedVram, $gpuData
                }
                # when not on Windows, only engine utilization is returned (this is our else)
                return $gpuData
            
            }

            # check for reg keys, $isWindows or not for total ram
            if ($registry) {
                # unpacking both return values from Get-GpuData
                $usedVram, $gpuData = Get-GpuData

                # VRAM pourcentage
                $vramPercent = ($usedVram / $totalVram) * 100

                # converting vram data to show-bar
                $vramBar = Show-Bar $vramPercent -filler $Filler -empty $Empty
            }
            else {
                $gpuData = Get-GpuData
            }


            # 3d engine filtering, and getting the sum from cooked values
            # only engtype_3D indicate 3D load, so we sum those here
            $gpuSum = $gpuData | Where-Object InstanceName -match "engtype_3D" | Measure-Object CookedValue -Sum | Select-Object -ExpandProperty Sum

            # converting gpu 3d engine usage data to show-bar
            $videoBar = Show-Bar $gpuSum -filler $Filler -empty $Empty

            
            # drawing the bar for the gpu, registry is checked
            if ($registry) {
                Write-Host $gpuName
                Write-Host ("GPU  : [{0}] {1,5:F1}%" -f $videoBar, $gpuSum) -ForegroundColor Green
                Write-Host ("VRAM : [{0}] {1,5:F1}% ({2,3:F1}/{3,2:F0}GB)" -f $vramBar, $vramPercent, $usedVram, $totalVram) -ForegroundColor Green
            }
            else {
                Write-Host $gpuName
                Write-Host ("GPU  : [{0}] {1,5:F1}%" -f $videoBar, $gpuSum) -ForegroundColor Green
            }
            Write-Host # adds newline for proper spacing
        }


        # show RAM usage bar if flag is set
        if ($Ram) {
            $memBar = Show-Bar $memPercent -filler $Filler -empty $Empty
            Write-Host "Memory"
            Write-Host ("RAM  : [{0}] {1,5:F1}% ({2,4:F1}/{3,2:F0}GB)" -f $memBar, $memPercent, $usedMem, $totalMem) -ForegroundColor Green
            Write-Host # adds newline for proper spacing
        }

        # show disk usage if Disk flag is set
        if ($Disk) {
            Write-Host "DriveName   UsedGB   FreeGB   TotalGB" -ForegroundColor White
            foreach ($drive in $diskData) {
                # some padding to align the : with others
                $driveLetter = ($drive.DeviceID.Split(":")[0]).PadRight(5) + ":"
                Write-Host ("{0,0} {1,11} {2,8} {3,9}" -f $driveLetter, 
                    $drive.UsedGB, 
                    $drive.FreeGB, 
                    $drive.TotalGB) -ForegroundColor Green
            }
            Write-Host # adds newline for proper spacing
        }

        # show header for the process list table
        Write-Host "PID     Name                     CPU%    Memory(MB)" -ForegroundColor White # lots of padding, cause process names are weird
        # getting processes data
        $processes = Get-Process

        # for each item in the pipeline (all the processes data we have), 1 output object per process
        $processes | ForEach-Object {
            $id = $_.Id
            $processName = $_.ProcessName
            $cpuTime = [double]($_.CPU) # sum of CPU time in seconds from start

            # figure out CPU percentage by comparing current time to previous measurement
            $cpuPercent = 0
            if ($prevCpuTimes.ContainsKey($id)) {
                $delta = $cpuTime - $prevCpuTimes[$id]  # how much CPU time this process used since last loop
                # convert delta to percentage
                # difference between the current CPU time and the previous CPU time
                # keep it at zero if something reports a negative value (some kind of clamping)
                # % is seconds of CPU time used (the delta).. divided by $RefreshSeconds and $coreCount, then multiply by 100
                $cpuPercent = [math]::Max(0, [math]::Round((($delta / $RefreshSeconds) / $coreCount) * 100, 1))
            }
            $prevCpuTimes[$id] = $cpuTime  # save current time for next comparison

            # custom objects for clean table draw
            [PSCustomObject]@{
                PID    = $id
                Name   = $processName
                CPU    = $cpuPercent
                Memory = [math]::Round($_.WorkingSet64 / 1MB, 1)
            }

        } | Sort-Object CPU -Descending | 
        Select-Object -First $MaxProcesses | 
        ForEach-Object {
            # colored processes: red for high CPU, yellow for medium, green for low
            $color = if ($_.CPU -gt 80) { "Red" } elseif ($_.CPU -gt 50) { "Yellow" } else { "Green" }

            # trim long process names
            $name = $_.Name.Substring(0, [Math]::Min(23, $_.Name.Length))

            Write-Host ("{0,-7} {1,-23} {2,4:N1} % {3,12:N1}" -f $_.PID, $name, $_.CPU, $_.Memory) -ForegroundColor $color
        }

        Write-Host # adds newline for proper spacing
        Write-Host "Press Q to quit" -ForegroundColor Blue

        Test-WindowSize $totalRows # test the window size after a draw cycle, make sure next draw fits the screen properly

        if ([Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq "Q") { 
            [Console]::CursorVisible = $true  # show cursor again before exiting
            return
        }
  
        Start-Sleep $RefreshSeconds
    }
}

# make these functions available when someone imports this module
Export-ModuleMember -Function Show-Help, Get-WindowSize, Start-PshTop