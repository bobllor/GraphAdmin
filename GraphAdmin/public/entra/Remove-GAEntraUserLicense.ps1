function Remove-GAEntraUserLicense{
    <#
        .SYNOPSIS
            Removes licenses from a user.
        
        .DESCRIPTION
            Removes licenses from a user.
        
        .PARAMETER Licenses
            A collection of licenses that are the official Microsoft product name of the product 
            to be removed. This must match what Microsoft officially uses. 
            
            This is a required value and is case sensitive.

            For example, "Exchange Online (Plan 1)" is the official product name.

            To view all available product names:
                - https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference
                - https://admin.cloud.microsoft/?referrer=entra#/licenses
        
        .NOTES
            Author: Tri Nguyen
            Date: December 16th, 2026
    #>

    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $UserId,
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $Licenses
    )

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    $licenseTable = Get-Content -Raw "$privatePath\data\$GAEntraLicensesJson" | ConvertFrom-Json -AsHashTable

    $keys = [PSCustomObject]@{
        SkuId = "skuId"
    }

    <# FUNCTIONS #>
    function Test-License{
        <#
            .DESCRIPTION
                Checks if the all given licenses exists in the product table.
            
            .OUTPUTS
                System.Management.Automation.PSCustomObject[]
        #>

        $errors = @()

        foreach($license in $Licenses){
            if(-not ($licenseTable.ContainsKey($license))){
                $errors += [PSCustomObject]@{
                    InvalidLicense = $license
                }
            }
        }

        return $errors
    }

    <# MAIN #>
    $licenseErrors = Test-License
    if($licenseErrors.length -gt 0){
        write-error "Invalid licenses were found in the Licenses collection"
        write-error "To view supported licenses, run Get-SupportedEntraLicenses"
        write-output $licenseErrors
        return
    }

    $removeLicenses = @()
    foreach($license in $Licenses){
        $product = $licenseTable[$License]
        
        $removeLicenses += $licenseTable[$license][$keys.SkuId]
    }

    $requestBodies = @()

    foreach($user in $UserId){
        $body = [PSCustomObject]@{
            AddLicenses = @() # not used here but is still required in the body
            RemoveLicenses = $removeLicenses
        }

        $request = @{
            id = (New-Guid).Guid
            url = "/users/$user/assignLicense"
            method = "POST"
            headers = @{
                "content-type" = "application/json"
            }
            body = $body
        }

        $requestBodies += $request
    }

    $batchRequests = New-BatchRequestCollection -Collection $requestBodies
    # TODO: format into proper output
    $responses = Invoke-Batch -Requests $batchRequests

    return $responses
}