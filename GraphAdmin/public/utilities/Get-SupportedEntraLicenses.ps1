function Get-SupportedEntraLicenses{
    <#
        .DESCRIPTION
            Retrieves the available Entra licenses for GraphAdmin.
        
        .OUTPUTS
            System.Management.Automation.PSCustomObject[]

        .PARAMETER IncludePlans
            Includes the plans for each license.
    #>

    param(
        [switch] $IncludePlans
    )

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    $licenses = Get-Content -Raw "$privatePath\data\$GAEntraLicensesJson" | ConvertFrom-Json -Depth 100 -AsHashTable

    $availableLicenses = @()

    foreach($key in $licenses.Keys){
        $license = $licenses[$key]

        $obj = @{
            License = $license["productName"]
        }

        if($IncludePlans){
            $obj["Plans"] = $license["servicePlans"].Keys
        }

        $availableLicenses += [PSCustomObject]$obj
    }

    return $availableLicenses
}