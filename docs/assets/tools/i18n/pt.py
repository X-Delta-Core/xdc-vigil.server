"""European Portuguese board strings for build_docs_assets.py (same keys and shapes as ARCH_EN, REQ_EN and DS_EN).

The rest of the European Portuguese strings are inline in the generator.
"""
STRINGS = {
    "arch_overview": {
        "kicker": "ARQUITETURA · v1",
        "device": "EM CADA DISPOSITIVO",
        "shells": [("Camada macOS", ["Swift · NSPanel acima", "da barra de menus"]),
                   ("Camada Windows", ["Ícone Win32 na área", "de notificação, aviso"]),
                   ("Android / iOS", ["A app Flutter", "é a app inteira"])],
        "ui_title": "Interface Flutter (Dart)",
        "ui_lines": ["Frota, página do servidor, emparelhamento, entrega ao PC; o notch e o ícone recebem dados daqui.",
                     "Um só código para todas as plataformas; camadas nativas alojam-no onde o SO pede."],
        "core_line": "Igual em todas as plataformas. Sem UI, sem código nativo.",
        "core_chips": ["cripto", "emparelhamento", "pedidos assinados", "entrega", "cliente HTTP"],
        "ks_title": "Cofre de chaves da plataforma",
        "ks_lines": ["Keychain (só este dispositivo) · Android Keystore · Windows DPAPI.",
                     "Sela a semente Ed25519 do dispositivo; só assina dentro do núcleo Rust."],
        "server": "NO SERVIDOR",
        "keel_title": "XDC Keel · módulo Vigil",
        "keel_lines": ["/api/vigil/pair/*  emparelhar", "/api/vigil/v1/*  API do dispositivo", "dispositivos, papéis, revogação",
                       "cache de nonces, janela de 60 s", "registo de auditoria"],
        "key_title": "Chave de identidade do Keel",
        "key_lines": ["Ed25519; a chave pública vai", "no QR code e é fixada"],
        "set_title": "Definições → Vigil",
        "set_lines": ["Ofertas, aprovação humana,", "lista de dispositivos e Revogar"],
        "v2_title": "Previsto para a v2",
        "v2_line": "relay sem acesso aos dados, push",
        "signed": "assinado",
        "alt": ("Arquitetura do Vigil: em cada dispositivo, camadas nativas alojam uma interface Flutter que chama um núcleo Rust "
                "partilhado (criptografia, emparelhamento, pedidos assinados, entrega) através do flutter_rust_bridge, com as chaves "
                "seladas pelo cofre de chaves da plataforma; no servidor, o módulo Vigil do XDC Keel responde aos pedidos assinados."),
    },
    "arch_request": {
        "kicker": "PEDIDO ASSINADO · v1",
        "msg_label": "mensagem assinada (linhas unidas por \\n)",
        "body_hash": "hex(SHA-256(body))",
        "hdr_label": "cabeçalhos enviados com o pedido",
        "headers": [("X-Vigil-Device", "id do dispositivo"), ("X-Vigil-Time", "segundos Unix"),
                    ("X-Vigil-Nonce", "16 bytes aleatórios, base64url"), ("X-Vigil-Signature", "base64url")],
        "rejects": "Keel recusa: relógio > 60 s, nonce visto em 10 min, dispositivo revogado, má assinatura.",
        "alt": ("Pedido assinado: a mensagem XDC-VIGIL-REQ-v1, método, caminho, hora, nonce e o SHA-256 do corpo, "
                "assinada com a chave Ed25519 do dispositivo e enviada em quatro cabeçalhos X-Vigil."),
    },
    "ds": {
        "colour": "COR",
        "groups": [("Superfícies", ["Fundo", "Superfície", "Superfície 2", "Linha", "Notch"]),
                   ("Texto e destaque", ["Texto", "Texto 2", "Dourado", "Dourado claro", "Dourado escuro"]),
                   ("Estados", ["Operacional", "Aviso", "Crítico", "Manutenção", "Repouso"])],
        "palette_alt": "Tokens de cor do Vigil: superfícies, texto e destaque dourado, e os cinco estados.",
        "type": "TIPOGRAFIA",
        "manrope": "Interface · 800 / 700 / 600 / 400",
        "fraunces": "Palavras em destaque · itálico 500",
        "mono": "Valores técnicos · 600 / 400",
        "scale": ["Display", "Título", "Cabeçalho", "Corpo", "Legenda", "Kicker"],
        "type_alt": ("Tipografia do Vigil: Manrope para a interface, Fraunces itálico para palavras em destaque, JetBrains Mono "
                     "para valores técnicos, e a escala de tamanhos."),
        "machines": "IMAGENS DAS MÁQUINAS",
        "devices": ["Portátil", "Mac mini", "PC de secretária", "Servidor de rack", "VPS", "Placa"],
        "devices_alt": ("Biblioteca de imagens de máquinas: portátil, Mac mini, computador de secretária, servidor de rack, "
                        "VPS e placa."),
        "components": "COMPONENTES",
        "glyphs_title": "Símbolos do notch",
        "glyphs": ["Servidor", "Site", "Sem contacto", "Manutenção", "Aviso", "Crítico"],
        "ring_title": "Anel do servidor",
        "ring_legend": ["Disco", "Memória", "CPU"],
        "strip_title": "Faixa do notch",
        "buttons_title": "Botões e estado",
        "buttons": ["Abrir Keel", "Túnel…", "Cancelar"],
        "chips": ["Operacional", "Aviso", "Crítico", "Manutenção"],
        "components_alt": ("Componentes do Vigil: símbolos do notch, o anel do servidor, a faixa do notch, botões e "
                           "etiquetas de estado."),
    },
}
