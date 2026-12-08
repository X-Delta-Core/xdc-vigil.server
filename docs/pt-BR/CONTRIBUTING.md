<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<img src="../assets/v1/lang-pt-BR-on.svg" height="30" alt="Português (Brasil) (esta página)"/>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-en.svg" width="100%" alt="XDC Vigil · Contributing"/>

# Contribuir para o Vigil

O código é público para ler e usar, mas **nada entra sem a aprovação do autor**.

1. Faça um **fork**, crie seu branch e abra um **pull request** para `main`.
2. **Assine o [CLA](../../CLA.md)** uma vez: um bot comenta no PR e você responde com a frase indicada.
3. As verificações automáticas precisam passar: testes Rust (`cargo test --manifest-path core/Cargo.toml`), vetores (`python tools/gen_vectors.py --check`) e assinaturas (`python scripts/sign.py --check`).
4. Arquivos novos recebem a linha `XDC-SIG` com `python scripts/sign.py`. Não remova nem altere essas linhas.
5. O autor (`@Leonwardo`) revisa e é o único que aceita ou recusa.

O protocolo de pareamento é um contrato com o XDC Keel: nunca muda só aqui. Vulnerabilidades: veja [SECURITY.md](../../SECURITY.md), nunca um issue público.

O guia completo (Flutter, Rust, pastas, imagens da documentação) está em [inglês](../../CONTRIBUTING.md).

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
