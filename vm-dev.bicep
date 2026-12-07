param adminUsername string = 'azureuser'
@secure()
param adminPassword string

param virtualMachines_vnet_dev_poc_001_name string = 'vnet-dev-poc-001'
param networkInterfaces_vnet_dev_poc_001664_name string = 'vnet-dev-poc-001664'
param virtualNetworks_vnet_germanywestcentral_1_name string = 'vnet-germanywestcentral-1'
param networkSecurityGroups_vnet_dev_poc_001_nsg_name string = 'vnet-dev-poc-001-nsg'
param bastionHosts_vnet_germanywestcentral_1_bastion_name string = 'vnet-germanywestcentral-1-bastion'

resource networkSecurityGroups_vnet_dev_poc_001_nsg_name_resource 'Microsoft.Network/networkSecurityGroups@2025-09-01' = {
  name: networkSecurityGroups_vnet_dev_poc_001_nsg_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: '2026-12-14 18:35:00'
  }
  properties: {
    securityRules: []
  }
}

resource virtualNetworks_vnet_germanywestcentral_1_name_resource 'Microsoft.Network/virtualNetworks@2025-09-01' = {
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

resource virtualMachines_vnet_dev_poc_001_name_resource 'Microsoft.Compute/virtualMachines@2026-04-01' = {
  name: virtualMachines_vnet_dev_poc_001_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: '2026-12-14 18:35:00'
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
          id: networkInterfaces_vnet_dev_poc_001664_name_resource.id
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

resource bastionHosts_vnet_germanywestcentral_1_bastion_name_resource 'Microsoft.Network/bastionHosts@2025-09-01' = {
  name: bastionHosts_vnet_germanywestcentral_1_bastion_name
  location: 'germanywestcentral'
  sku: {
    name: 'Developer'
  }
  properties: {
    dnsName: 'omnibrain.germanywestcentral.bastionglobal.azure.com'
    scaleUnits: 2
    virtualNetwork: {
      id: virtualNetworks_vnet_germanywestcentral_1_name_resource.id
    }
    ipConfigurations: []
  }
}

resource virtualNetworks_vnet_germanywestcentral_1_name_snet_germanywestcentral_1 'Microsoft.Network/virtualNetworks/subnets@2025-09-01' = {
  parent: virtualNetworks_vnet_germanywestcentral_1_name_resource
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

resource networkInterfaces_vnet_dev_poc_001664_name_resource 'Microsoft.Network/networkInterfaces@2025-09-01' = {
  name: networkInterfaces_vnet_dev_poc_001664_name
  location: 'germanywestcentral'
  tags: {
    DeallocateAfter: '2026-12-14 18:35:00'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAddress: '172.16.0.4'
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: virtualNetworks_vnet_germanywestcentral_1_name_snet_germanywestcentral_1.id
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
      id: networkSecurityGroups_vnet_dev_poc_001_nsg_name_resource.id
    }
    nicType: 'Standard'
    auxiliaryMode: 'None'
    auxiliarySku: 'None'
  }
}
