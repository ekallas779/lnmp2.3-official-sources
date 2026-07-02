#!/usr/bin/env bash

Install_SourceGuardian()
{
    Echo_Red "SourceGuardian Loader automatic installation has been removed."
    Echo_Red "Reason: no stable, vendor-controlled direct archive URL could be verified for unattended installation."
    return 1
}

Uninstall_SourceGuardian()
{
    Echo_Red "SourceGuardian Loader uninstall helper is not available in this hardened package."
    return 1
}
