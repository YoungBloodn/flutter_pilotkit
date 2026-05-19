# Security Policy

Flutter PilotKit is designed for local development and testing. It exposes powerful controls through a Flutter debug/profile VM Service connection.

## Supported Versions

Security fixes are expected to target the latest published version.

## Reporting A Vulnerability

Please report security issues privately to the project maintainers. If this repository is hosted under an organization, use the organization's preferred private disclosure channel.

Do not include production secrets, private tokens, user data, or internal service URLs in public issues.

## Operational Guidance

- Do not expose Flutter debug/profile VM Service ports to untrusted networks.
- Prefer loopback addresses such as `127.0.0.1`.
- Review generated debug bundles before sharing; PilotKit redacts common tokens, but application-specific secrets may still appear in logs.
- Do not enable PilotKit as a remote-control surface for production apps.
