<#
	.SYNOPSIS
		Replacement for the SCCM OSD MDT ZTINICConfig.wsf
	
	.DESCRIPTION
		Capture static network adapter information to SCCM OSD variable to be reapplied after booting from WinPE

	.FUNCTIONALITY
		Will only run if a static IP address is set.
		Based on the MDT Capture Network Settings script "ZTINICConfig.wsf"
		Follows the same logic and configuration as closely as possible to ZTINICConfig.wsf
		Not all adapter properties from ZTINICConfig.wsf are captured. Only required settings and a few other properties are captured
	
	.EXAMPLE
		Task sequence step as "Run PowerShell Script" with execution policy in Bypass
		Select the package with the script
		Script Name: Capture-OSDZTINICConfig.ps1	

	.OUTPUTS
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

	.LINK
		SCCM OSD Migrate Network Adapter Settings and associated variables - https://learn.microsoft.com/en-us/intune/configmgr/osd/understand/task-sequence-variables#OSDMigrateAdapterSettings
		Legacy MDT Capture Network Settings - https://learn.microsoft.com/en-us/intune/configmgr/mdt/task-sequence-steps#capture-network-settings
		Legacy ZTINICConfig.wsf - https://learn.microsoft.com/en-us/intune/configmgr/mdt/scripts#ztinicconfigwsf

	.CHANGELOG
		v1 - Initial release
#>

[CmdletBinding()]
param ()

BEGIN
{
	#TODO: Check for IP enabled adapters with DHCP disabled and capture adapter properties
	$NetworkAdapters = Get-WmiObject Win32_NetworkAdapterConfiguration | ? { $_.IPEnabled -eq "True" -and $_.DHCPEnabled -eq $false }
	
	if ($NetworkAdapters) #Network adapters with static IP address found
	{
		#CMTrace log function
		function Write-CMTraceLog
		{
		<#
			.SYNOPSIS
				Creates a log file formatted for CMTrace.exe
			
			.DESCRIPTION
				https://www.ephingadmin.com/powershell-cmtrace-log-function/
			
			.PARAMETER Message
				Output message
			
			.PARAMETER ErrorMessage
				Output Extra Error Message
			
			.PARAMETER Component
				Output Component
			
			.PARAMETER Type
				Normal - White Message
				Warning - Yellow Message
				Error - Red Message
			
			.PARAMETER LogFile
				Path to the log file
			
			.EXAMPLE
				Write-CMTraceLog -Message "This is a normal message" -Type Information -Component "Normal Component" -LogFile $LogFile
				Write-CMTraceLog -Message "This is a warning" -Type Warning -Component "Test Component" -LogFile $LogFile
				Write-CMTraceLog -Message "This is an Error!" -Type Error -Component "Error Component" -LogFile $LogFile
				Write-CMTraceLog -Message "This is a message with an Error!" -Type Error -Component "Error Component" -ErrorMessage "SomeErrorVar" -LogFile $LogFile
			
			.NOTES
				Adapted from https://www.ephingadmin.com/powershell-cmtrace-log-function/
		#>
			
			[CmdletBinding()]
			param
			(
				[Parameter(Mandatory = $true)]
				$Message,
				[Parameter(Mandatory = $false)]
				$ErrorMessage,
				[Parameter(Mandatory = $false)]
				$Component,
				[Parameter(Mandatory = $true)]
				[ValidateSet('Information', 'Warning', 'Error')]
				[string]$Type,
				[Parameter(Mandatory = $true)]
				$LogFile
			)
			
		<#
		Type: 1 = Normal, 2 = Warning (yellow), 3 = Error (red)
		#>
			$Time = Get-Date -Format "HH:mm:ss.ffffff"
			$Date = Get-Date -Format "MM-dd-yyyy"
			
			if ($ErrorMessage -ne $null)
			{
				[int]$Type = 3
			}
			if ($Component -eq $null)
			{
				$Component = " "
			}
			
			if ($Type -eq "Information")
			{
				[int]$Type = 1
			}
			elseif ($Type -eq "Warning")
			{
				[int]$Type = 2
			}
			elseif ($Type -eq "Error")
			{
				[int]$Type = 3
			}
			
			$LogMessage = "<![LOG[$Message $ErrorMessage" + "]LOG]!><time=`"$Time`" date=`"$Date`" component=`"$Component`" context=`"`" type=`"$Type`" thread=`"`" file=`"`">"
			$LogMessage | Out-File -Append -Encoding UTF8 -FilePath $LogFile
		}
		
		#TODO: Invoke the TS Environment
		$script:TSEnv = New-Object -ComObject Microsoft.SMS.TSEnvironment
		
		#Set script log path and file
		$script:LogPath = $TSEnv.Value("_SMSTSLogPath")
		
		if ($LogPath -notmatch "SMSTS")
		{
			$script:LogPath = "$($env:SystemRoot)\CCM\Logs\SMSTSLog"
		}
		
		$Logfile = "$LogPath\OSD_NicConfig_Capture.log"
		
		#TODO: Write first log entry
		Write-CMTraceLog -Message "Starting network adapter configuration capture." -Type Information -Component "NicConfig Capture" -LogFile $LogFile
	}
	else #Static IP network adapters not found, exit quietly
	{
		exit 0
	}
}
PROCESS
{
	#TODO: Set variable to migrate OSD Adapter settings
	$TSEnv.Value("OSDMigrateAdapterSettings") = "True"
	
	#TODO: Set network adapters count - OSDAdapterCount
	#First adapter found must be 0. OSDAdapterCount starts at 0 to assign first adapter found to 0.
	[int]$AdapterCount = 0
	
	#TODO: Parse network adapter list and capture associated settings.
	foreach ($a in $NetworkAdapters)
	{
		Write-CMTraceLog -Message "Setting OSD variables." -Type Information -Component "NicConfig Capture" -LogFile $LogFile
		
		#TODO: Assign network adapter properties to OSD variables
		try # Try one or more commands
		{
			#Get IPv4 Name, DHCP setting, and MAC address
			$TSEnv.Value("OSDAdapter$($AdapterCount)Name") = "Ethernet$($AdapterCount)" #Adapter name set manually due to difficulty capturing adapter name in PE
			$TSEnv.Value("OSDAdapter$($AdapterCount)EnableDHCP") = $a.DHCPEnabled
			$TSEnv.Value("OSDAdapter$($AdapterCount)MacAddress") = $a.MacAddress
			
			#Get IPv4 address list
			if ($a.IPAddress.count -gt 1)
			{
				$IPAddress = $a.IPAddress | ? {$_ -like "*.*.*.*"}
			}
			$TSEnv.Value("OSDAdapter$($AdapterCount)IpAddressList") = $IPAddress
			
			#Get IPv4 subnet mask
			if ($a.IPSubnet.count -gt 1)
			{
				$IPSubnet = $a.IPSubnet | ? { $_ -like "*.*.*.*" }
			}
			$TSEnv.Value("OSDAdapter$($AdapterCount)SubnetMask") = $IPSubnet
			
			#Get IPv4 default gateway and NetBios options
			if ($a.DefaultIPGateway.count -gt 1)
			{
				$DefaultIPGateway = $a.DefaultIPGateway | ? { $_ -like "*.*.*.*" }
			}
			$TSEnv.Value("OSDAdapter$($AdapterCount)Gateways") = $DefaultIPGateway
			$TSEnv.Value("OSDAdapter$($AdapterCount)TCPIPNetBiosOptions") = $a.TCPIPNetBiosOptions
			
			#Get IPv4 DNS settings and registration configuration
			if ($a.DNSServerSearchOrder.count -gt 1)
			{
				$DNSServerSearchOrder = $a.DNSServerSearchOrder | ? { $_ -like "*.*.*.*" }
			}
			else
			{
				$DNSServerSearchOrder = $a.DNSServerSearchOrder
			}
			$TSEnv.Value("OSDAdapter$($AdapterCount)DNSServerList") = $DNSServerSearchOrder
			$TSEnv.Value("OSDAdapter$($AdapterCount)EnableFullDNSRegistration") = $a.FullDNSRegistrationEnabled
			
			#Get adapter caption, description, and IPv4 IP filter
			$TSEnv.Value("OSDEnableTCPIPFiltering") = $a.IPFilterSecurityEnabled #New
			$TSEnv.Value("OSDAdapter$($AdapterCount)Caption") = $a.Caption
			$TSEnv.Value("OSDAdapter$($AdapterCount)Description") = $a.Description
		}
		catch [System.Exception] # Catch specific types of exceptions thrown by one of those commands
		{
			#Log adapter capture error and continue
			Write-CMTraceLog -Message "Network adapter configurationcapture failed. Error: $($_.Exception)" -Type Error -Component "NicConfig Capture" -LogFile $LogFile
			#return $_.Exception.Message
		}
		
		#TODO: Log captured network adapter index information
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)Name: $($TSEnv.Value("OSDAdapter$($AdapterCount)Name"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)MigrateAdapterSettings: $($TSEnv.Value("OSDMigrateAdapterSettings"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)EnableDHCP: $($TSEnv.Value("OSDAdapter$($AdapterCount)EnableDHCP"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)MacAddress: $($TSEnv.Value("OSDAdapter$($AdapterCount)MacAddress"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)IpAddressList: $($TSEnv.Value("OSDAdapter$($AdapterCount)IpAddressList"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)SubnetMask: $($TSEnv.Value("OSDAdapter$($AdapterCount)SubnetMask"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)Gateways: $($TSEnv.Value("OSDAdapter$($AdapterCount)Gateways"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)TCPIPNetBiosOptions: $($TSEnv.Value("OSDAdapter$($AdapterCount)TCPIPNetBiosOptions"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)DNSServerList: $($TSEnv.Value("OSDAdapter$($AdapterCount)DNSServerList"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)EnableFullDNSRegistration: $($TSEnv.Value("OSDAdapter$($AdapterCount)EnableFullDNSRegistration"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)Caption: $($TSEnv.Value("OSDAdapter$($AdapterCount)Caption"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		Write-CMTraceLog -Message "OSDAdapter$($AdapterCount)Description: $($TSEnv.Value("OSDAdapter$($AdapterCount)Description"))" -Type Information -Component "NicConfig Capture" -LogFile $LogFile -ErrorAction SilentlyContinue
		
		$AdapterCount = $AdapterCount + 1
	}
	
	#TODO: Set total adapter count to OSDAdapterCount variable
	$TSEnv.Value("OSDAdapterCount") = $AdapterCount
	
	#TODO: Log final adapter count
	Write-CMTraceLog -Message "OSDAdapterCount count: $($TSEnv.Value("OSDAdapterCount"))." -Type Information -Component "NicConfig Capture" -LogFile $LogFile
	Write-CMTraceLog -Message "Network adapter configuration capture script completed." -Type Information -Component "NicConfig Capture" -LogFile $LogFile
}