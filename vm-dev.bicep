// Reusable development VM deployment template.
// Creates a Windows Server VM including networking and Azure Bastion Developer.
// Supports automatic deallocation through the DeallocateAfter resource tag.
param project string
param environment string
param timestamp string
param deallocateAfter string

@secure()
param adminPassword string

param adminUsername string = 'azureuser'
param vmSize string = 'Standard_B2s'

// Keep the Windows computer name within its 15-character limit.
var computerNameBase = 'vm-${environment}-${project}'
var computerName = take(computerNameBase, 15)
var location =  resourceGroup().location

var vmName = 'vm-${environment}-${project}-${timestamp}'
var nicName = replace(vmName, 'vm-', 'nic-')
var nsgName = replace(vmName, 'vm-', 'nsg-')
var publicIpName = replace(vmName, 'vm-', 'pip-')

var vnetName = 'vnet-${location}-1'
var bastionName = '${vnetName}-bastion'

// NSG
resource nsg 'Microsoft.Network/networkSecurityGroups@2025-09-01' = {
  name: nsgName
  location: location
  tags: {
    DeallocateAfter: deallocateAfter
  }
  properties: {
    securityRules: []
  }
}

// Vnet
resource vnet 'Microsoft.Network/virtualNetworks@2025-09-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '172.16.0.0/16'
      ]
    }
    privateEndpointVNetPolicies: 'Disabled'
    virtualNetworkPeerings: []
    enableDdosProtection: false
  }
}

// vVM
resource vm 'Microsoft.Compute/virtualMachines@2026-04-01' = {
  name: vmName
  location: location
  tags: {
    DeallocateAfter: deallocateAfter
  }
  zones: [
    '1'
  ]
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    additionalCapabilities: {
      hibernationEnabled: false
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2025-datacenter-azure-edition'
        version: 'latest'
      }
      osDisk: {
        osType: 'Windows'
        name: '${vmName}_OsDisk'
        createOption: 'FromImage'
        caching: 'ReadWrite'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
        deleteOption: 'Delete'
        diskSizeGB: 127
      }
      dataDisks: []
      diskControllerType: 'SCSI'
    }
    osProfile: {
      computerName: computerName
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByPlatform'
          automaticByPlatformSettings: {
            rebootSetting: 'IfRequired'
          }
          assessmentMode: 'ImageDefault'
          enableHotpatching: true
        }
      }
      secrets: []
      allowExtensionOperations: true
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    securityProfile: {
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
      securityType: 'TrustedLaunch'
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            deleteOption: 'Detach'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

// Bastion
resource bastion 'Microsoft.Network/bastionHosts@2025-09-01' = {
  name: bastionName
  location: location
  // Intentionally hard-coded: use the free Developer SKU for this learning and test project.
  sku: {
    name: 'Developer'
  }
  properties: {
    dnsName: 'omnibrain.germanywestcentral.bastionglobal.azure.com'
    scaleUnits: 2
    virtualNetwork: {
      id: vnet.id
    }
    ipConfigurations: []
  }
}

// Subnet
resource subnet 'Microsoft.Network/virtualNetworks/subnets@2025-09-01' = {
  parent: vnet
  name: 'snet-germanywestcentral-1'
  properties: {
    addressPrefixes: [
      '172.16.0.0/24'
    ]
    delegations: []
    privateEndpointNetworkPolicies: 'Disabled'
    privateLinkServiceNetworkPolicies: 'Enabled'
  }
}

// Public IP
resource publicIp 'Microsoft.Network/publicIPAddresses@2025-09-01' = {
  name: publicIpName
  location: location
  tags: {
    DeallocateAfter: deallocateAfter
  }
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

// NIC
resource nic 'Microsoft.Network/networkInterfaces@2025-09-01' = {
  name: nicName
  location: location
  tags: {
    DeallocateAfter: deallocateAfter
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: subnet.id
          }
          publicIPAddress: {
            id: publicIp.id
          }
          primary: true
          privateIPAddressVersion: 'IPv4'
        }
      }
    ]
    dnsSettings: {
      dnsServers: []
    }
    enableAcceleratedNetworking: false
    enableIPForwarding: false
    disableTcpStateTracking: false
    networkSecurityGroup: {
      id: nsg.id
    }
    nicType: 'Standard'
    auxiliaryMode: 'None'
    auxiliarySku: 'None'
  }
}
