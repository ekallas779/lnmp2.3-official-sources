#!/usr/bin/env bash

Install_eAccelerator()
{
    Echo_Red "eAccelerator automatic installation has been removed."
    Echo_Red "Reason: no stable, vendor-controlled direct archive URL could be verified for unattended installation."
    return 1
}

Uninstall_eAccelerator()
{
    Echo_Red "eAccelerator uninstall helper is not available in this hardened package."
    return 1
}
