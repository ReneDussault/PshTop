@{
    RootModule        = 'PshTop.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '00000000-0000-0000-0000-000000000000'
    Author            = 'René Zed Dussault'
    CompanyName       = ''
    Copyright         = '(c) 2025 René "Zed" Dussault'
    Description       = 'PshTop - htop-like system monitor for PowerShell'
    PowerShellVersion = '7.5'
    RequiredModules   = @()
    FileList          = @('PshTop.psm1')
    FunctionsToExport = @('Start-PshTop', 'Show-Help', 'Get-WindowSize')
}