# Journal para iPhone

O app Journal em SwiftUI: páginas com fotos no meio do texto, adesivos, gravação de áudio, Spotify, capas, sentimentos, categorias, registro rápido em post-its, arquivo por mês, memórias, humor do ano, inspiração, cápsula do tempo e busca.

Tudo fica salvo **no seu iPhone** (SwiftData). Fotos e áudios ficam na pasta do app.

## Do que você precisa

- Um Mac com **Xcode 16** ou mais novo (grátis na App Store do Mac)
- iPhone com **iOS 17** ou mais novo e um cabo
- Um Apple ID (a conta grátis serve)

## Passo a passo

1. **Abra o projeto:** descompacte o .zip e dê dois cliques em `Journal.xcodeproj`. Se o Xcode sugerir atualizar as configurações do projeto, aceite.
2. **Conecte sua conta:** no Xcode, vá em *Xcode › Settings › Accounts*, clique em **+** e entre com seu Apple ID.
3. **Assinatura:** no painel da esquerda, clique em **Journal** (ícone azul) › alvo **Journal** › aba **Signing & Capabilities**:
   - marque *Automatically manage signing*;
   - em *Team*, escolha seu nome (Personal Team);
   - se aparecer erro de *Bundle Identifier*, troque o final de `com.journal.diario.xxxxx` por qualquer outra palavra sua.
4. **Prepare o iPhone:** conecte o iPhone no Mac e confie no computador. No iPhone, ative **Ajustes › Privacidade e Segurança › Modo de Desenvolvedor** (ele reinicia).
5. **Rode:** no topo do Xcode, escolha seu iPhone na lista de aparelhos e aperte **▶︎ (Run)**.
6. **Primeira abertura:** se o iPhone disser que o desenvolvedor não é confiável, vá em **Ajustes › Geral › VPN e Gerenciamento de Dispositivos**, toque no seu Apple ID e em **Confiar**.

> Com a conta grátis da Apple, o app instalado vale por **7 dias**. Depois disso é só conectar o iPhone e apertar ▶︎ de novo; seus dados continuam lá. Com a conta paga de desenvolvedor (US$ 99/ano) ele dura 1 ano e dá para usar o TestFlight.

## Onde está cada coisa

| Arquivo | O que tem |
|---|---|
| `Journal/JournalApp.swift` | Início do app e menu no topo |
| `Journal/Theme.swift` | Cores, fontes, sentimentos, categorias e sugestões padrão |
| `Journal/Models.swift` | Como as páginas e post-its são salvos |
| `Journal/HomeAndQuick.swift` | Início e registro rápido |
| `Journal/Pages.swift` | Arquivo, categorias, memórias, humor, inspiração, cápsula e busca |
| `Journal/Editor.swift` | A página de escrever, adesivos, música, sentimentos e categorias |
| `Journal/Support.swift` | Caixa de texto que acompanha o cursor, gravador e player do Spotify |
| `Journal/Assets.xcassets` | Ícone, gatinhos, adesivos e capas |
| `Journal/Fonts` | Fontes Mali e Pacifico (licença OFL, arquivos na pasta principal) |

## Observações

- O ícone é um desenho original feito para este app; o arquivo editável está em `Arte/AppIcon.svg`.
- O app abre com Face ID (ou o código do iPhone). O bloqueio está em `Journal/AppLock.swift`.
- O player do Spotify dentro do app toca prévias de 30 segundos; com a conta do Spotify logada no navegador do iPhone ele toca a música inteira. O botão "Abrir no Spotify" abre no app do Spotify.
- As páginas escritas na versão do navegador (artefato) não passam sozinhas para o iPhone. `Journal/Importer.swift` importa um pacote colocado em `Documents/Importar` do app, sem duplicar o que já foi trazido.
