<p align="right">
<img src="docs/assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="docs/pt-PT/SECURITY.md"><img src="docs/assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
</p>

<img src="docs/assets/v1/page-security-en.svg" width="100%" alt="XDC Vigil · Security — report it privately. How to disclose a vulnerability and what happens next."/>

# Security policy

Vigil holds keys that can act on servers. A flaw in it can matter more than a flaw in most apps, so reports are welcome and taken seriously.

## Reporting a vulnerability

**Do not open a public issue, discussion or pull request for a vulnerability.**

Send an e-mail to **operations@xdeltacore.com** with:

- what is affected (app and platform, `vigil-core`, the pairing protocol, or the Keel side of it) and the version or commit;
- the steps to reproduce it, or a proof of concept;
- what an attacker gains, and what they need first (network position, a paired device, physical access…);
- whether you want to be credited, and under which name.

Please use test servers and test devices only. Do not access data that is not yours, do not degrade other people's servers, and give us a reasonable time to fix the problem before you talk about it publicly.

## What happens next

1. You receive an acknowledgement.
2. The report is reproduced and its severity assessed.
3. The fix is prepared privately. When the problem is in the pairing protocol, it is fixed in Vigil and in XDC Keel together, because both implement the same contract.
4. A release is published and the [CHANGELOG](CHANGELOG.md) says what was fixed. You are credited if you wish.

## Scope

In scope: the apps in this repository, the shared Rust core, the pairing protocol and signed requests as implemented here, local storage of keys and cached data, and anything that would let a device be added, act or stay paired without the confirmations described in the [architecture](docs/architecture.md).

Problems in XDC Keel itself can be sent to the same address.

## Supported versions

Vigil is in development and has no released version yet. Once releases exist, security fixes go to the latest release.

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
