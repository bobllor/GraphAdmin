$AuthError = "Session is not authenticated to Microsoft Graph, run Connect-MgGraph to authenticate"

function Test-MgAuthentication{
    <#
        .DESCRIPTION
            Checks if the current session is authenticated
            to the Graph SDK.
    #>

    if(-not (Get-MgContext)){
        return $false
    }

    return $true
}