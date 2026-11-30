# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in Relief Inventory, please report it responsibly.

**Do not open a public issue.**

Include:
- Description of the vulnerability
- Steps to reproduce
- Impact assessment

## Supported Versions

| Version | Supported |
| ------- | --------- |
| latest  | Yes       |

## Security Practices

This project uses [KeyGuard](https://github.com/smigolsmigol/keyguard) to enforce:
- Secret detection in source code
- CI/CD supply chain integrity (pinned actions, least-privilege permissions)
- Credential hygiene (.gitignore, AI tool exclusions)
