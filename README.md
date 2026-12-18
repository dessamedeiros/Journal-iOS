<p align="center">
  <img src="Arte/AppIcon.svg" width="140" alt="Ícone do Journal: um gatinho branco lendo um diário">
</p>

<h1 align="center">Journal</h1>

<p align="center">Um diário pessoal fofo para iPhone, com gatinhos, adesivos e Face ID.<br>Feito em SwiftUI, e tudo fica salvo só no seu aparelho.</p>

<p align="center">
  <img src="Arte/telas/inicio.png" width="23%" alt="Tela inicial, com capa, contadores e últimas páginas">
  <img src="Arte/telas/pagina.png" width="23%" alt="Página do diário, com sentimentos, categorias e adesivos">
  <img src="Arte/telas/rapido.png" width="23%" alt="Mural de post-its do registro rápido">
  <img src="Arte/telas/arquivo.png" width="23%" alt="Arquivo, com o calendário do mês">
</p>
<p align="center">
  <img src="Arte/telas/humor.png" width="23%" alt="Humor do ano, com um quadradinho colorido por dia">
  <img src="Arte/telas/capsula.png" width="23%" alt="Cápsulas do tempo trancadas">
  <img src="Arte/telas/bloqueio.png" width="23%" alt="Tela de bloqueio com Face ID">
</p>

<p align="center"><sub>As páginas das imagens são exemplos inventados.</sub></p>

## O que ele faz

- **Páginas:** texto com fotos no meio, adesivos, gravação de áudio, músicas do Spotify e capa própria
- **Registro rápido:** uma frase, uma foto e como você está, em post-its num mural
- **Sentimentos e categorias:** os prontos e os que você criar
- **Arquivo e busca:** calendário por mês e busca em tudo o que você escreveu
- **Memórias e humor:** lembranças do mesmo dia, resumo do mês e o ano em cores
- **Inspiração:** sugestões para quando a página em branco assusta
- **Cápsula do tempo:** cartas que ficam trancadas até a data escolhida
- **Face ID:** o app tranca ao sair e pede seu rosto (ou o código do iPhone) ao voltar

## Como instalar no seu iPhone

Você precisa de um Mac com **Xcode 16** ou mais novo, um iPhone com **iOS 17** ou mais novo, um cabo e um Apple ID (a conta grátis serve).

1. **Baixe o projeto** e abra o `Journal.xcodeproj`:
   ```bash
   git clone https://github.com/dessamedeiros/Journal-iOS.git
   ```
2. **Conecte sua conta:** em *Xcode › Settings › Accounts*, clique em **+** e entre com seu Apple ID.
3. **Assinatura:** clique em **Journal** (ícone azul) › alvo **Journal** › aba **Signing & Capabilities**. Em *Team*, escolha o seu nome, e troque o *Bundle Identifier* por um só seu, como `com.seunome.journal`.
4. **Prepare o iPhone:** conecte o cabo, confie no computador e ative **Ajustes › Privacidade e Segurança › Modo de Desenvolvedor**.
5. **Rode:** escolha seu iPhone no topo do Xcode e aperte **▶︎**.
6. **Primeira abertura:** se o iPhone disser que o desenvolvedor não é confiável, vá em **Ajustes › Geral › VPN e Gerenciamento de Dispositivos**, toque no seu Apple ID e em **Confiar**.

> Com a conta grátis da Apple, o app vale por **7 dias**. Depois é só conectar o iPhone e apertar ▶︎ de novo, sem apagar o app: seus dados continuam lá.

## Onde está cada coisa

| Arquivo | O que tem |
|---|---|
| `Journal/JournalApp.swift` | Início do app e menu no topo |
| `Journal/AppLock.swift` | Bloqueio com Face ID |
| `Journal/Theme.swift` | Cores, fontes, sentimentos, categorias e sugestões padrão |
| `Journal/Models.swift` | Como as páginas e post-its são salvos (SwiftData) |
| `Journal/HomeAndQuick.swift` | Início e registro rápido |
| `Journal/Pages.swift` | Arquivo, categorias, memórias, humor, inspiração, cápsula e busca |
| `Journal/Editor.swift` | A página de escrever |
| `Journal/Components.swift` | Peças usadas em várias telas |
| `Journal/Support.swift` | Caixa de texto, gravador e player do Spotify |
| `Journal/Importer.swift` | Importa páginas de um pacote em `Documents/Importar`, sem duplicar |
| `Journal/Assets.xcassets` | Ícone, gatinhos, adesivos e capas |
| `Arte` | Ícone editável e imagens deste README |

## Observações

- O player do Spotify toca prévias de 30 segundos; "Abrir no Spotify" abre a música no app deles.
- Suas páginas, fotos e áudios ficam só no iPhone. Apagar o app apaga tudo.
- As fontes Mali e Pacifico usam a licença OFL ([Mali](OFL-Mali.txt), [Pacifico](OFL-Pacifico.txt)).
