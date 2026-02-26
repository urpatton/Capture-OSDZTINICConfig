## SYNOPSIS
```
Replacement for the SCCM OSD MDT ZTINICConfig.wsf
```

## DESCRIPTION
```
Capture static network adapter information to SCCM OSD variable to be reapplied after booting from WinPE
```

## FUNCTIONALITY
```
Will only run if a static IP address is set.
Based on the MDT Capture Network Settings script "ZTINICConfig.wsf"
Follows the same logic and configuration as closely as possible to ZTINICConfig.wsf
Not all adapter properties from ZTINICConfig.wsf are captured. Only required settings and a few other properties are captured
```

## EXAMPLE
```
Task sequence step as "Run PowerShell Script" with execution policy in Bypass
Select the package with the script
Script Name: Capture-OSDZTINICConfig.ps1
```

## OUTPUTS
```
Log Files
Log file is only created if network adapter with static IP address is found
OSD_NicConfig_Capture.log - Log file written to _SMSTSLogPath

OSD Variables
OSDMigrateAdapterSettings - Specifies whether the task sequence captures the network adapter information
OSDAdapterCount - Specifies the number of network adapters installed on the destination computer
OSDAdapter#Index - Index of the network adapter settings in the array of settings
OSDAdapter#Name - The name of the network connection as it appears in the network connections control panel program
OSDAdapter#EnableDHCP - Enable Dynamic Host Configuration Protocol (DHCP) for the adapter
OSDAdapter#MacAddress - MAC address used to match settings to the physical network adapter
OSDAdapter#IpAddressList - Comma-delimited list of IP addresses for the adapter
OSDAdapter#SubnetMask - Comma-delimited list of subnet masks
OSDAdapter#Gateways - Comma-delimited list of IP gateway addresses
OSDAdapter#TCPIPNetBiosOptions - Options for NetBIOS over TCP/IP
OSDAdapter#DNSServerList - Comma-delimited list of DNS servers for the adapter
OSDAdapter#EnableFullDNSRegistration - Set to true to register the IP address for the adapter in DNS under the full DNS name for the computer
OSDAdapter#Caption - Short description of the connection name
OSDAdapter#Description - Description of the network adapter if set
```

## LINKS
```
SCCM OSD Migrate Network Adapter Settings and associated variables - https://learn.microsoft.com/en-us/intune/configmgr/osd/understand/task-sequence-variables#OSDMigrateAdapterSettings
Legacy MDT Capture Network Settings task sequence step - https://learn.microsoft.com/en-us/intune/configmgr/mdt/task-sequence-steps#capture-network-settings
Legacy MDT ZTINICConfig.wsf - https://learn.microsoft.com/en-us/intune/configmgr/mdt/scripts#ztinicconfigwsf
```

## CHANGELOG
```
v1 - Initial release
```
