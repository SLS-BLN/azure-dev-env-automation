param adminUsername string = 'azureuser'
@secure()
param adminPassword string


param name string
param deallocateAfter string

param virtualMachines_vnet_dev_poc_001_name string = 'vnet-dev-poc-001'
param networkInterfaces_vnet_dev_poc_001664_name string = 'vnet-dev-poc-001664'
param virtualNetworks_vnet_germanywestcentral_1_name string = 'vnet-germanywestcentral-1'
param networkSecurityGroups_vnet_dev_poc_001_nsg_name string = 'vnet-dev-poc-001-nsg'
param bastionHosts_vnet_germanywestcentral_1_bastion_name string = 'vnet-germanywestcentral-1-bastion'

// nsg
resource nsg 'Microsoft.Network/networkSecurityGroups@2025-09-01' = {
  name: networkSecurityGroups_vnet_dev_poc_001_nsg_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: deallocateAfter
  }
  properties: {
    securityRules: []
  }
}

// vnet
resource vnet 'Microsoft.Network/virtualNetworks@2025-09-01' = {
  name: virtualNetworks_vnet_germanywestcentral_1_name
  location: 'germanywestcentral'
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

// vm
resource vm 'Microsoft.Compute/virtualMachines@2026-04-01' = {
  name: virtualMachines_vnet_dev_poc_001_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: deallocateAfter
  }
  zones: [
    '1'
  ]
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_B2s'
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
        name: '${virtualMachines_vnet_dev_poc_001_name}_OsDisk_1_0249ef9282644f658b89425990a6bb0e'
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
      computerName: 'vnet-dev-poc-00'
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

// bastion
resource bastion 'Microsoft.Network/bastionHosts@2025-09-01' = {
  name: bastionHosts_vnet_germanywestcentral_1_bastion_name
  location: 'germanywestcentral'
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

// subnet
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

// nic
resource nic 'Microsoft.Network/networkInterfaces@2025-09-01' = {
  name: networkInterfaces_vnet_dev_poc_001664_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: deallocateAfter
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAddress: '172.16.0.4'
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: subnet.id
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
