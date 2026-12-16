function Split-String{
    <#
        .DESCRIPTION
            Takes a string and a delimiter to split into an array of strings.

            Each item will automatically be trimmed and if it is an empty string,
            it will be ignored.
        
        .OUTPUTS
            string[]

        .PARAMETER String
            The string used to split.
        
        .PARAMETER Delimiter
            The delimiter of the string to split on.

            By default it uses a newline as the delimiter.
        
        .EXAMPLE
            Split-String `
                -String "user0@contoso.com
                user1@contoso.com
                user2@contoso.com" `
            Uses the delimiter "`n" to split the string into an array of 3 strings.
        
        .NOTES
            Author: Tri Nguyen
            Date: October 28th, 2026
    #>

    param(
        [Parameter(Mandatory=$true)]
        [string] $String,
        [string] $Delimiter = "`n"
    )

    $tempArr = $String.split($delimiter)
    $arr = @()

    foreach($str in $tempArr){
        $str = $str.trim()
        
        if($str -ne ""){
            $arr += $str
        }
    }

    return $arr
}