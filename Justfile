[windows]
set shell := ["powershell.exe", "-NoLogo", "-Command"]

SUBMODULE := "submodules/ytf-rocket"

# Update ytf-rocket submodule to the given commit and stage the gitlink
update-submodule commit:
    git -C {{ SUBMODULE }} fetch origin
    git -C {{ SUBMODULE }} checkout {{ commit }}
    git add {{ SUBMODULE }}
