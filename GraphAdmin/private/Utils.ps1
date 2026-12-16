function Assert{
    param(
        [bool] $Status,
        [string] $Message = "Assertion failed"
    )

    if(-not $Status){
        throw $Message
    }
}