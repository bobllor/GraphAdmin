function Get-SupportedEntraLicenses{
    <#
        .DESCRIPTION
            Retrieves the available Entra licenses for GraphAdmin.
        
        .OUTPUTS
            System.Management.Automation.PSCustomObject[]

        .PARAMETER IncludePlans
            Includes the plans for each license.
        
        .NOTES
            Author: Tri Nguyen
            Date: December 16th, 2026
    #>

    param(
        [switch] $IncludePlans
    )

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    $licenses = Get-Content -Raw "$privatePath\data\$EntraLicensesJson" | ConvertFrom-Json -Depth 100 -AsHashTable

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