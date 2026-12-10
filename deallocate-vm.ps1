param (
    [Parameter(Mandatory = $true)]
    [string] $ResourceGroupName,

    [Parameter(Mandatory = $true)]
    [string] $VMName
)

$ErrorActionPreference = 'Stop'

try {
    $null = Disable-AzContextAutosave -Scope Process
    $AzureContext = (Connect-AzAccount -Identity).Context

    # Log the requested action before deallocating the VM
    $Timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss K'
    Write-Output "[$Timestamp] Deallocation requested for VM '$VMName' in resource group '$ResourceGroupName'."

    Stop-AzVM `
        -ResourceGroupName $ResourceGroupName `
        -Name $VMName `
        -Force `
        -NoWait `
        -DefaultProfile $AzureContext

    Write-Output "Deallocation command submitted for VM '$VMName'."
}
catch {
    Write-Error "Failed to deallocate VM '$VMName' in resource group '$ResourceGroupName': $_"
    throw
}