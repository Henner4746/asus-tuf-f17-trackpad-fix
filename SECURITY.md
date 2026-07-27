# Security Policy

## Reporting a Vulnerability

Please open a private security advisory on GitHub or contact the repository owner directly if you find a vulnerability.

Do not upload personal device serial numbers, Windows usernames, full driver inventories, or screenshots containing private system information to public issues.

## Driver Safety

This project installs a Windows driver and changes device-related registry settings. Run it only on systems you control. The script verifies bundled driver hashes and the Authenticode signature of the catalog file before installation.
