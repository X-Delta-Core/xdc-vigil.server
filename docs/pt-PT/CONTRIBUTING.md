<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<img src="../assets/v1/lang-pt-PT-on.svg" height="30" alt="Português (esta página)"/>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-pt.svg" width="100%" alt="XDC Vigil · Contribuir — propor uma melhoria. Ambiente Flutter e Rust, assinaturas, o CLA e a revisão do autor."/>

# Contribuir para o Vigil

O código é público para qualquer pessoa ler e usar, mas **nada entra sem a aprovação do autor**. Obrigado por quereres ajudar.

## Como funciona

1. Faz **fork** do repositório e cria o teu ramo.
2. Abre um **pull request** para `main` com uma descrição clara do que muda e porquê.
3. **Assina o CLA** (uma vez): um bot comenta no PR e basta responderes com a frase que ele mostra. O texto está em [CLA.md](CLA.md).
4. As verificações correm automaticamente no GitHub e têm de passar: testes Rust, os vetores de verificação cruzada e as assinaturas dos ficheiros.
5. O PR fica **pendente**: o autor (`@Leonwardo`) revê, pode pedir alterações e é o único que aceita ou recusa. Ninguém pode enviar diretamente para `main`.

## Termos

- Confirmas que o código é teu e aceitas o [CLA](CLA.md) e a **secção 4 da [licença](../../LICENSE)**: a X Delta Core pode usar, modificar e relicenciar a tua contribuição como parte do Vigil. A autoria continua a ser tua.
- Não removas nem alteres as linhas `XDC-SIG` no topo dos ficheiros. Os ficheiros novos recebem a sua com `python scripts/sign.py`.
- Segurança: nunca abras um issue público para uma vulnerabilidade. Vê [SECURITY.md](SECURITY.md).
- O protocolo de emparelhamento é um contrato com o XDC Keel (`docs/vigil-pairing.md` no repositório do Keel). Nunca muda só aqui: sobe a versão do protocolo e entra nos dois repositórios ao mesmo tempo.
- Tudo o que toca em confiança (chaves, emparelhamento, assinaturas, armazenamento) fica em `core/`, em Rust, com testes. A interface nunca decide se um servidor é de confiança.
- Sem dependências novas sem discussão prévia, sobretudo em `core/`.
- Documentação: os ficheiros em inglês são a referência; as traduções ficam em `docs/<língua>/`.

## Desenvolvimento

Precisas de **Rust** (estável, 1.75 ou mais recente), **Python 3.11+** (para o script de assinaturas e os vetores de teste) e, para as apps, do **SDK do Flutter** com as ferramentas de cada plataforma: Xcode no macOS, Visual Studio com C++ no Windows, Android Studio e NDK para Android.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Núcleo partilhado
cargo test --manifest-path core/Cargo.toml                          # com o transporte HTTPS
cargo test --manifest-path core/Cargo.toml --no-default-features    # só lógica, transporte simulado

# Vetores de verificação cruzada (implementação de referência em Python)
pip install cryptography
python tools/gen_vectors.py --check

# Assinaturas
python scripts/sign.py            # acrescenta a linha XDC-SIG aos ficheiros novos
python scripts/sign.py --check    # só verifica, como no CI
```

A app Flutter está em `app/` e chega ao núcleo pelo `flutter_rust_bridge` (o crate da ponte é `app/rust`, fixado na mesma versão do gerador de código). Dentro de `app/`: `flutter pub get` e depois `flutter run -d macos`, `-d windows` ou um dispositivo Android. Depois de mudar a API Rust em `app/rust/src/api/`, gera de novo as ligações com `flutter_rust_bridge_codegen generate`.

A tabela de pastas e as ferramentas que geram as imagens da documentação estão no [CONTRIBUTING em inglês](../../CONTRIBUTING.md#development).

O autor não é obrigado a aceitar nenhuma contribuição.

<img src="../assets/v1/footer-pt.svg" width="100%" alt="XDC Vigil, da X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
