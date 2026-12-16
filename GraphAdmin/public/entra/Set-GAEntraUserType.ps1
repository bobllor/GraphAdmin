function Set-GAEntraUserType{
    <#
        .DESCRIPTION
            Sets the user type of entra ID users to a Guest or Member. 
            Requires User.ReadWrite permissions.

            It will convert all given users to the specified type.
        
        .PARAMETER Type
            The membership type of the entra ID user.
            
            Allowed values:
                - Guest
                - Member

        .PARAMETER UserId
            An array of UPNs or user IDs that are to be converted to a user type.
        
        .NOTES
            Author: Tri Nguyen
            Date: September 1st, 2026
    #>

    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string[]] $UserId,

        [Parameter(Mandatory)]
        [ValidateSet("Guest", "Member")]
        [string] $Type
    )

    $privatePath = Split-Path -Path "$PSScriptRoot" -Parent | Split-Path -Parent | Join-Path -ChildPath "private"
    get-childitem -path "$privatePath\*.ps1" | % { . $_.FullName }

    if(-not (Test-MgAuthentication)){
        write-error "$AuthError"
        return
    }

    $apiUrl = "/users"
    $requestBodies = @()

    foreach($item in $UserId){
        $requestBodies += @{
            id = (New-Guid).Guid
            url = "$apiUrl/$item"
            method = "PATCH"
            body = @{
                userType = $Type
            }
            headers = @{
                "content-type" = "application/json"
            }
        }
    }

    $batchReqCollection = Create-BatchRequestCollection -Collection $requestBodies
    $responses = Invoke-Batch -Requests $batchReqCollection

    # TODO: add proper output response
    return $responses
}