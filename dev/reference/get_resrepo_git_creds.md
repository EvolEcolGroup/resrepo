# Get git credentials if they are available

This function checks the URL of the `origin` remote (the one resrepo
pushes to) and determines if the credentials are set up for SSH or HTTPS
access. Without an `origin` remote, the type is "none"; for other urls
(a local path, `file://` or `http://`), the type is "other" and no
credentials are used.

## Usage

``` r
get_resrepo_git_creds()
```

## Value

A list containing the type of credentials, the URL, and the GitHub PAT
if applicable.
