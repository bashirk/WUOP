@{
    RootModule = 'WUOrchestrator.psm1'
    ModuleVersion = '1.0.0'
    GUID = 'a1b2c3d4-e5f6-7890-1234-567890abcdef'
    Author = 'Windows Update Team'
    CompanyName = 'Microsoft Corporation'
    Copyright = '(c) 2024 Microsoft Corporation. All rights reserved.'
    Description = 'PowerShell module for managing Windows Update Orchestrator service'
    PowerShellVersion = '5.1'
    
    FunctionsToExport = @(
        'Get-WUOrchStatus',
        'Set-WUOrchRing',
        'Invoke-WUOrchFailureSimulation',
        'Test-WUOrchRollback',
        'Get-WUOrchLogs',
        'Restart-WUOrchService',
        'Invoke-WUOrchCommand'
    )
    
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    
    PrivateData = @{
        PSData = @{
            Tags = @('WindowsUpdate', 'Orchestrator', 'Management', 'Admin')
            LicenseUri = 'https://opensource.org/licenses/MIT'
            ProjectUri = 'https://github.com/microsoft/windows-update-orchestrator'
            IconUri = ''
            ReleaseNotes = 'Initial release of Windows Update Orchestrator PowerShell module'
        }
    }
}