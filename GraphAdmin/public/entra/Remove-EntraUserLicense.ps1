function Remove-EntraUserLicense{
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

    $PrivatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$PrivatePath\*.ps1" | % { . $_.FullName }
    $constants = Import-PowerShellDataFile -Path "$PrivatePath\data\ModuleConstants.psd1"

    $CsvPath = Join-Path -Path "$privatePath" -ChildPath "data\$($constants.EntraLicensesCsvFile)"

    <# MAIN #>
    $removeLicenses = @()
    $licenseErrors = @()

    foreach($licenseName in $Licenses){
        try{
            # TODO: look into support for sku ID or sku part number in the future
            $licenseObj = Get-CsvEntraLicense -CsvPath "$CsvPath" -ProductName "$licenseName"

            $removeLicenses += $licenseObj.skuId
        }catch{
            $failedObj = [PSCustomObject]@{
                FailedLicense = $licenseName 
                Reason = $_.Exception.Message
            }

            $licenseErrors += $failedObj
        }
    }

    if($licenseErrors.length -gt 0){
        return $licenseErrors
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
    $batchRes = Invoke-Batch -Requests $batchRequests
    $responses = ConvertFrom-BatchResponse -BatchResponse $batchRes

    return $responses
}