# Reusable VM deallocation runbook.
# Deallocates virtual machines when the DeallocateAfter tag has expired.
# Intended for Azure Automation using a managed identity.
#
# Use Write-Output instead of Write-Host.
# This ensures messages are captured in Azure Automation job logs.

Connect-AzAccount -Identity | Out-Null

$now = (Get-Date).ToUniversalTime()

Write-Output "Current UTC time: $now"

# Get all VMs and evaluate the DeallocateAfter tag.
$vms = Get-AzVM

foreach ($vm in $vms)
{
    # Skip VMs without a deallocation schedule.
    if (-not $vm.Tags -or -not $vm.Tags.ContainsKey("DeallocateAfter"))
    {
        continue
    }

    try {
        $deallocateAfter = [DateTimeOffset]::Parse(
            $vm.Tags["DeallocateAfter"]
            ).UtcDateTime
        }
    catch {
        Write-Output "Invalid DeallocateAfter tag on VM: $($vm.Name)"
        continue
        }


    Write-Output "----------------------------------------"
    Write-Output "VM: $($vm.Name)"
    Write-Output "DeallocateAfter: $deallocateAfter"

    # Deallocate the VM when the configured runtime has expired.
    if ($now -ge $deallocateAfter)
    {
        Write-Output "Deallocating VM: $($vm.Name)"

        Stop-AzVM `
            -ResourceGroupName $vm.ResourceGroupName `
            -Name $vm.Name `
            -Force

        Write-Output "VM deallocated: $($vm.Name)"
    }
    else
    {
        Write-Output "VM still within allowed runtime"
    }

    Write-Output "----------------------------------------"
}

Write-Output "Deallocation runbook completed"


