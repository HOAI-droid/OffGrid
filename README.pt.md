<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – mensageiro sem rede" width="100%">
</p>

<p align="center">
  <a href="README.md">Deutsch</a> · <a href="README.en.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <b>Português</b> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <b>Escrever quando não há rede.</b><br>
  De celular para celular por Bluetooth, wi-fi e LoRa – criptografado, através de muitos aparelhos.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;APK Android</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;IPA iPhone</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Experimentar no navegador</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">Instalar num módulo LoRa</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protocolo (alemão)</a>
  &nbsp;·&nbsp;
  <a href="#roteiro">Roteiro</a>
</p>

> **Estado:** desenvolvimento inicial. Para Android há um APK de teste no link de download
> (gerado automaticamente a cada versão, ainda não testado em aparelhos reais). A versão para navegador
> usa o núcleo real e se conecta por bluetooth a um celular com OffGrid ou um módulo LoRa (Chrome/Edge). Para iPhone há uma IPA sem assinatura para assinar você mesmo (veja abaixo); TestFlight virá depois.


## Baixar e instalar

| Aparelho | Arquivo |
|---|---|
| Android (Android 7 ou superior) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (iOS 15 ou superior) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (sem assinatura) |

O GitHub recompila os dois arquivos a cada mudança. São versões de teste, não para emergências reais.

**Android**
1. Abra no celular o link para `OffGrid.apk` e baixe o arquivo.
2. Toque no arquivo. Se o Android perguntar sobre "instalar apps desconhecidos", permita para o navegador
   (ou o app Arquivos), volte e toque em "Instalar".
3. Se o Google Play Protect avisar ("app desconhecido"): "Instalar mesmo assim".
4. Abra o app, digite um nome, permita Bluetooth, localização (necessária para a busca Bluetooth) e notificações.
5. Atualizar: instale a nova APK do mesmo jeito. Se o Android disser "App não instalado" (outra chave),
   desinstale antes o app antigo: contatos e conversas se perdem.
   **Dezembro de 2026:** novo formato de rádio. Atualize todos os celulares e regrave os módulos LoRa. Versões antigas e novas
   só se entendem em chamadas de emergência e "Estou em segurança", não em mensagens normais.

**iPhone** (sem App Store; a Apple só permite isso com assinatura própria)
1. Instale o [Sideloadly](https://sideloadly.io) num PC ou Mac (Windows: também iTunes e iCloud de
   apple.com, não da Microsoft Store).
2. Baixe `OffGrid-iOS.ipa`, conecte o iPhone pelo cabo e toque em "Confiar" no iPhone.
3. Arraste a IPA para o Sideloadly, informe um Apple ID (um gratuito basta; de preferência um separado só
   para isso) e clique em "Start". O app é assinado com esse Apple ID e instalado no iPhone.
4. No iPhone: *Ajustes → Geral → VPN e Gerenciamento de Dispositivos* → seu Apple ID → "Confiar".
   A partir do iOS 16, ative também *Ajustes → Privacidade e Segurança → Modo de Desenvolvedor* (reinicia).
5. Abra o app, permita Bluetooth e notificações. Deixe-o aberto: em segundo plano os iPhones mal se encontram.
6. Com Apple ID gratuito o app funciona por **7 dias**; depois repita o passo 3 (os dados ficam).
   Com um Mac e Xcode você também pode compilar (veja "Para desenvolvedores").

---

## Do que se trata?

**OffGrid** é um mensageiro para lugares e momentos sem rede móvel: festivais, trilhas, acampamentos,
apagões, catástrofes.

- **Sem rede:** os celulares falam diretamente entre si, por Bluetooth e wi-fi.
  Depois vem LoRa com pequenos módulos de rádio, para alcance de vários quilômetros.
- **Malha (mesh):** se o destinatário estiver longe demais, outros celulares OffGrid repassam a mensagem.
  Eles não conseguem lê-la.
- **Paciente:** se o destinatário não estiver alcançável, a mensagem fica até 24 h na rede e chega
  assim que houver um caminho.
- **Criptografia de ponta a ponta:** X25519 + ChaCha20-Poly1305, assinaturas Ed25519.
  Os contatos são confirmados pessoalmente pela impressão digital.
- **Mensagens minúsculas:** um codec de texto próprio economiza cerca de 60 % dos bytes. Figurinhas e
  logos de perfil vêm em todo app e custam 1 ou 2 bytes.
- **Feito para emergências:** SOS com posição, modo soterrado que envia sinais de vida por dias, busca de
  resgate para socorristas, "estou seguro" e busca de pessoas, um mapa de situação compartilhado (água,
  perigo, ponto de encontro …) e frases de emergência prontas, que cada um lê no seu idioma.
- **Proteção para pessoas em perigo:** transmitir discreto ou invisível, apagar tudo com um gesto,
  disfarçar o app de calculadora.
- **Compartilhar sem internet:** um celular distribui o app pelo próprio wi-fi; quem não pode instalar
  participa pelo navegador.
- **Tudo em ASCII:** a interface é feita de texto animado, como um terminal, mas colorido.

## Capturas de tela

Telas reais do app (geradas automaticamente pelos testes; o app estava em alemão):

| Conversas | Conversa | Enquete, encontro | Foto em ASCII |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| SOS | Estou seguro | Busca de pessoas | Frases de emergência |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Mapa | Mapa (cidade) | Mapa de situação | Eu | Configurações |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Soterrado | Busca de resgate | Proteção | Modo calculadora |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## O que já existe

**Núcleo (Rust, `core/og-core`)**
- ✅ Identidade: par de chaves, apelido `nome#7f3a`, impressão digital, logo de perfil em 2 bytes
- ✅ Criptografia com chave que muda diariamente; o remetente fica oculto para quem repassa
- ✅ Malha: inundação controlada, rotas aprendidas, nova tentativa em caso de perda
- ✅ Resistente à carga: o alcance cresce a cada nova tentativa (7 → 11 → 15 saltos), e além disso em rotas
  aprendidas; SOS passa na frente da fila; freio de envio por vizinho contra celulares que inundam a rede
- ✅ Proteção no núcleo: repassar, confirmar e responder buscas podem ser desligados separadamente
- ✅ Avisos "encontrado", mapa de situação com pontos e votos que ficam mais de 24 h na rede
- ✅ Confirmações: *entregue* e *lida*
- ✅ Guardar e repassar até 24 h, sincronização em encontros (filtro de Bloom)
- ✅ Conteúdos grandes (fotos, voz) divididos em fragmentos; só as partes que faltam são reenviadas
- ✅ SOS assinado para todos, traceroute
- ✅ "Estou seguro" assinado para todos, busca de pessoas por nome com respostas freadas
- ✅ Conteúdos: texto, status, figurinha, posição, encontro, contato, enquete, sensor, imagem, voz, perfil
- ✅ Codec de texto `og-pack` (mistura de contextos, cerca de 3,1 bits por caractere)
- ✅ Foto → ASCII com codec de imagem próprio (64 caracteres de largura em cor: muitas vezes menos de 1 KB)
- ✅ Camada de enlace Bluetooth: divisão em pacotes BLE, HELLO com perfil;
  marcador de emergência no nome anunciado (todo celular próximo contata soterrados)
- ✅ `og-web`: núcleo enxuto para convidados no navegador (WebAssembly, sem threads, ~190 KB compactado)
- ✅ Simulador para redes com muitos nós, teste de carga `cargo run --release --example load`

**App (Flutter, iOS e Android)**
- ✅ Motor ASCII: camadas de texto animadas, efeito de decodificação, scanlines, cores de destaque
- ✅ Configuração: idioma, nome e (opcional) um mapa offline da sua região
- ✅ Conversas com confirmações `~ > >> >>>`, contador de bytes ao digitar, confirmações de leitura desligáveis
- ✅ 36 figurinhas animadas, 12 logos de perfil animados
- ✅ **Bluetooth de celular para celular:** encontrar aparelhos próximos, adicionar contato pela impressão
  digital, deixar outros celulares repassarem as mensagens
- ✅ **Anexos:** posição, encontro com horário, enquetes com votação, sensores (bateria, pressão,
  altitude), foto em pontos ou em ASCII (48–96 caracteres, cor, contraste e brilho ajustáveis), mensagens
  de voz com Codec2 (150 bytes por segundo)
- ✅ **Frases de emergência:** frases prontas como "somos 4", "precisamos de água", "estrada bloqueada"
  (em `+` → `!  emergência`). Cada uma custa 1 byte e o destinatário a lê no **seu** idioma
- ✅ **SOS:** toque longo, escolher o tipo, enviado assinado com posição GPS para todos; os destinatários
  veem uma barra vermelha com distância e direção
- ✅ **Modo soterrado:** a tela fica preta e mostra só o essencial. O celular se anuncia por Bluetooth com
  economia, com um marcador de emergência que todo celular OffGrid próximo reconhece e contata na hora. O SOS
  se repete, primeiro a cada 10, depois a cada 30 minutos. O app estima a duração da bateria (primeiro
  estimada, depois medida) e dá dicas curtas como "bater em vez de gritar"
- ✅ **Busca de resgate** (emergência → *localizar*): celulares soterrados próximos pela força do sinal,
  suavizada, com histórico e "mais quente / mais frio" como um detector de vítimas de avalanche, bipe
  opcional. Vários soterrados aparecem separados, com nome e SOS. Outros socorristas veem "encontrado"
- ✅ **Mapa de situação:** toque longo no mapa para marcar um ponto: água, comida, abrigo, médico,
  energia, sinal, ponto de encontro, perigo, bloqueado, fogo, enchente, desabamento (16 bytes). Outros
  confirmam com "é verdade" ou "não vale mais"; o mapa mostra "confirmado por 7 · último há 40 min",
  pontos antigos ou contestados desbotam, perigos têm uma área tracejada
- ✅ **Modo de proteção** (em *eu*): normal, discreto (não se anuncia, mas repassa) ou invisível (só
  recebe). Opcionalmente "visível por um instante a cada 60 s" com um nome aleatório, para que dois
  celulares discretos se encontrem. Apagamento rápido com toque longo ou sacudindo 5 vezes
- ✅ **Modo calculadora:** o app parece uma calculadora comum (que calcula de verdade) e continua
  transmitindo por baixo. Volta só com o seu código e `=`; a calculadora continua mesmo após reiniciar
- ✅ **Continuar transmitindo em segundo plano (Android):** um serviço em primeiro plano com uma notificação
  silenciosa e fixa ("transmitindo em segundo plano · 3 por perto") mantém a malha e o modo soterrado
  ativos, mesmo com o app fechado
- ✅ **Estou seguro / busca de pessoas:** estado (seguro, levemente ferido, abrigo …), número de pessoas e,
  se quiser, posição aproximada (~1 km), aberto para todos. Outros te encontram pelo nome, mesmo dias depois:
  celulares que conhecem sua mensagem respondem à busca. Se alguém te procura, aparece uma barra amarela;
  um toque e a resposta é enviada
- ✅ **Mapa offline:** mapa base embutido (costas, fronteiras, regiões, rios, ~7.300 lugares), com zoom; mostra sua
  posição, posições compartilhadas, encontros e SOS. Um toque numa bolha de posição ou encontro leva direto ao mapa
- ✅ **Mapas offline para baixar:** o app detecta onde você está (ex.: Darmstadt → Hesse → Alemanha → Europa)
  e oferece níveis: os arredores com prédios, nomes de ruas, lojas e paradas (~11 MB), a região, seu próprio país com
  todas as ruas (Alemanha ~97 MB no celular, ~245 MB para baixar), outros países aproximados ou em detalhe. Com
  legenda. Fonte OpenStreetMap via OpenFreeMap, só no wi-fi (dados móveis com um botão), retomável.
  Mapas carregados passam a celulares próximos por wi-fi ou ponto de acesso (não por Bluetooth: grandes demais)
- ✅ **Busca no mapa sem rede:** lugares, ruas e pontos como «farmácia» nos mapas baixados; «por perto» mostra hospital, farmácia,
  água potável, banheiro e mais com a distância. Um resultado vai para um contato com um toque
- ✅ **Compartilhar a localização por um tempo:** de 15 min a 8 h com um contato ou grupo, mesmo com o celular no bolso.
  Os outros só veem a última posição no mapa, nunca um trajeto. Termina sozinho ou com um toque
- ✅ **Wi-fi de celular para celular:** na mesma rede wi-fi ou ponto de acesso, os celulares se encontram
  sozinhos (Bonjour), senão digita-se o endereço. Fotos e voz passam em uma fração de segundo;
  Bluetooth e wi-fi funcionam ao mesmo tempo
- ✅ **Wi-fi sem rede comum:** sem roteador nem ponto de acesso, os celulares se conectam direto por wi-fi:
  Android com Wi-Fi Aware (senão Wi-Fi Direct), iPhones com Multipeer. Em *3 malha* aparece *wi-fi direto*
- ✅ **Módulos de rádio LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): firmware próprio, instalado pelo navegador com escolha do país
  ([página de instalação](https://hoai-droid.github.io/OffGrid/flash/)). Os celulares se conectam por Bluetooth e as mensagens viajam quilômetros por LoRa.
  Sozinho, o módulo funciona como repetidor. E um **wi-fi de emergência** aberto: quem se conecta recebe a página de emergência, sem app
- ✅ **Usar também rádios Meshtastic:** um rádio Meshtastic existente é pareado em *configurações → LoRa & Meshtastic*. SOS, "estou em segurança",
  busca de pessoas e mensagens curtas passam então também pela rede Meshtastic, num canal próprio chamado
  "OffGrid", com freio e sem fotos para não sobrecarregar a outra rede. MeshCore vem depois
- ✅ **Compartilhar o app sem internet:** o celular abre seu próprio wi-fi e mostra dois QR codes (wi-fi e
  endereço). Androids baixam ali o app completo. iPhones e todos os outros participam na hora pelo
  navegador: uma página de emergência leve (~250 KB) com mensagens, frases de emergência, SOS,
  "estou seguro" e busca de pessoas. O navegador é um nó completo da malha
- ✅ **Versão para navegador** (núcleo Rust real em WebAssembly). Com **Web Bluetooth** (Chrome/Edge no Android, Windows,
  macOS, Linux) o navegador se conecta a um celular com OffGrid ou um módulo LoRa por perto e vira um nó
  completo da malha. Safari/iPhone e Firefox não têm Web Bluetooth; aí ajuda o wi-fi de um celular com OffGrid. Experimentar:
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Seis idiomas:** Deutsch, English, Español, Français, Português, Türkçe. O app usa o idioma do celular
  (senão inglês); dá para trocar na configuração inicial ou em *configurações*. SOS e confirmações viajam como códigos, cada um
  os lê no seu idioma
- ✅ Sem modo demo: nunca contatos ou SOS inventados. Se o rádio não puder enviar (bluetooth desligado,
  sem permissão, navegador), uma barra vermelha no topo de cada página diz por quê, com um botão para resolver.
  Um SOS sem conexão mostra "aguardando conexão" e sai assim que houver alguém ao alcance
- ✅ Chaves no chaveiro (Keychain/Keystore), contatos e conversas salvos com criptografia; é possível apagar e bloquear contatos
- ✅ **Contato por link ou código QR:** não é preciso se encontrar. Envie seu link por outro app ou deixe escanear o código
  e escrevam. Um link novo invalida os antigos
- ✅ **No chat:** responder com citação, copiar, apagar, buscar em todos os chats, silenciar,
  mensagens que se apagam sozinhas (1 hora, 1 dia, 1 semana)
- ✅ **Mudança para um novo celular:** arquivo de backup criptografado com senha (nome, contatos, grupos, chats)

## Roteiro

1. ✅ Núcleo Rust com testes e simulador de malha
2. ✅ Esqueleto do app Flutter com motor ASCII, telas, modo de simulação
3. ✅ Bluetooth de celular para celular (iOS e Android) – *teste em aparelhos reais pendente*
4. ⏳ Malha Bluetooth no dia a dia: funcionamento em segundo plano ✅ (serviço em primeiro plano no Android), bateria, muitos aparelhos
5. ✅ Wi-fi de celular para celular (mesma rede ou ponto de acesso) – wi-fi sem rede comum ✅ (Wi-Fi Aware/Direct, Multipeer) – pacotes de mapas ✅
6. ✅ Todos os tipos de conteúdo no app: foto → ASCII, mensagens de voz, enquetes, sensores, SOS, mapa com GPS
   e mapas de ruas para baixar ✅
7. ⏳ Primeira versão de teste: APK Android ✅ → [Baixar](https://github.com/HOAI-droid/OffGrid/releases/latest),
   IPA para iPhone ✅ para assinar você mesmo (Sideloadly), TestFlight virá depois
8. ✅ **Companheiro LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): firmware com escolha do país na instalação, repetidor, wi-fi de emergência aberto com
   a página de emergência (como o wi-fi de hotel) – *ainda não testado em hardware real; armazenamento no módulo e perfis de rádio virão depois*
9. ✅ **Modo soterrado:** após um SOS, o celular envia sinais de vida por dias, com economia
   (*medições de bateria em aparelhos reais pendentes*)
10. ✅ **Busca de resgate:** força do sinal de celulares em SOS próximos, "mais quente – mais frio" como um detector de avalanche
    (*calibrar a distância em aparelhos reais*)
11. ✅ **Modo de proteção** (normal / discreto / invisível, visível por um instante, apagamento rápido, modo calculadora)
12. ✅ **Mapa de situação:** pontos com votos, expiram conforme o tipo
13. ✅ **Resistência à carga:** no simulador chegam 99,8–100 % das mensagens com 100 celulares (antes ~60 %);
    SOS atravessa um congestionamento 7 vezes mais rápido

Mais tarde: rádios (UV-K5) e receptores (ATS-20+) como via de emergência, grupos.

## Como funciona

```
  App (Flutter, ASCII)          ┐
  ─────────────────────────────  │  em cada celular
  og-core (Rust)                 │
    conteúdos · og-pack · cripto │
    malha: repassar, guardar     │
  ─────────────────────────────  ┘
  Transportes:  Bluetooth · wi-fi · LoRa · rádio
```

Uma mensagem custa **34 bytes de controle** no ar, mais o conteúdo. Uma frase típica fica com 15–40 bytes
depois de compactada. Os detalhes estão em [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md) (em alemão).

## Para desenvolvedores

| Pasta | Conteúdo |
|---|---|
| `docs/PROTOKOLL.md` | Rascunho do protocolo OGP v0.1 (formatos, cripto, rádio, mapas), em alemão |
| `core/` | Núcleo Rust: identidade, cripto, malha, conteúdos, codec de texto, camada de enlace BLE, simulador |
| `firmware/` | Companheiro LoRa (C++, PlatformIO): Bluetooth ↔ LoRa, repetidor, wi-fi de emergência, página de instalação com escolha do país |
| `app/` | App Flutter (iOS primeiro, Android) |
| `app/rust/` | Ponte app ↔ núcleo (`flutter_rust_bridge`): nó de rádio real |
| `app/packages/og_ble/` | Bluetooth para iOS (Swift, CoreBluetooth) e Android (Kotlin), serviço em primeiro plano no Android, wi-fi direto (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | Wi-fi de celular para celular (TCP + Bonjour), combinado com Bluetooth |
| `.github/workflows/` | APK Android como release, versão para navegador no GitHub Pages |

O mapa base embutido vem do [Natural Earth](https://www.naturalearthdata.com) (domínio público);
é reconstruído com `tools/build_basemap.py`.
Pacotes de mapas: dados © colaboradores do [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), blocos do [OpenFreeMap](https://openfreemap.org).
As mensagens de voz usam a biblioteca Rust [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1).

Testar o núcleo:

```bash
cd core
cargo test
cargo run --release --example demo
```

Compilar o app (Flutter ≥ 3.50, Rust com rustup; para iOS um Mac com Xcode). A biblioteca Rust é
compilada automaticamente.

```bash
cd app
flutter pub get
flutter run
```

**iPhone sem App Store:** um Mac com Xcode, o iPhone no cabo e uma conta Apple gratuita bastam.
Em `app/` execute `flutter build ios` (ou `open ios/Runner.xcworkspace`), escolha sua equipe no Xcode em
*Signing & Capabilities* e torne o bundle ID único (ex.: `app.offgrid.seunome`), depois ▶ para o iPhone. No
iPhone, confie uma vez no desenvolvedor em *Ajustes → Geral → VPN e Gerenciamento de Dispositivos*. Com conta
gratuita o app funciona por 7 dias; depois é preciso instalar de novo. A CI compila o app iOS sem assinatura
a cada mudança (workflow `ios`) como verificação. Deixe o app aberto no iPhone: em segundo plano os iPhones
mal se encontram e a conexão com a internet cai.

Página de emergência para convidados no navegador (o núcleo em WebAssembly vai para `app/assets/guest/`;
sem ele o app oferece só o APK):

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

Testes do app (os testes de rádio precisam da biblioteca Rust para o computador):

```bash
cd app/rust && cargo build && cd ..
flutter test
```

Depois de mudanças em `app/rust/src/api/`, gerar de novo as ligações Dart:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Experimentar o Bluetooth:** abra o app em dois celulares e escolha o modo *rádio* em *3 malha*. Os celulares
aparecem um no outro em *por perto*. Toque em *+ contato* nos dois e compare a impressão digital; depois vocês
podem escrever. Com um terceiro celular no meio, a mensagem passa pelo do meio.

**Experimentar as funções de emergência** (também sem um segundo celular; é enviado assim que houver alguém ao alcance):
*!sos* → toque longo para SOS, *[ modo soterrado ]* para o modo soterrado; abas *seguro*, *pessoas* e
*localizar* (busca de resgate, precisa de um segundo celular em modo soterrado). Toque longo no mapa para
marcar um ponto; toque num ponto para votar. O modo de proteção e o apagamento rápido ficam em *4 eu*;
o modo calculadora e (Android) *continuar transmitindo em segundo plano*, em *4 eu → configurações*.

**Experimentar o wi-fi:** coloque os dois celulares na mesma rede wi-fi (ou um abre um ponto de acesso e o
outro se conecta), modo *rádio*. Os celulares aparecem em *por perto* com a marca *wi-fi*. Se não se
encontrarem, *configurações → wi-fi* mostra o seu endereço; digite-o no outro celular e toque em *conectar*.

**Builds automáticos (GitHub Actions):**

- *Versão para navegador:* gerada a cada push em `main` e publicada no GitHub Pages.
  Uma única vez: *Settings → Pages → Source: GitHub Actions*.
- *APK Android:* gerado a cada push em `main`, substitui a única release *android*.
  Para atualizar sem desinstalar é preciso uma chave fixa: executa uma vez `bash tools/android_key.sh`
  (guia-te pelos três secrets do GitHub) e guarda bem essa pasta.
- *iPhone:* gerado a cada push em `main` e iniciado no simulador.
- *Versões:* o Rust está fixo em `rust-toolchain.toml` (o rustup descarrega-o sozinho, também a partir do Xcode), o Flutter em
  `.github/actions/setup/action.yml`. `tools/check_vulns.py` procura todas as semanas falhas conhecidas nos pacotes externos.

## Licença

O OffGrid é software livre sob a **GNU General Public License, versão 3 ou posterior** ([LICENSE](LICENSE)): qualquer pessoa pode
usar, estudar, modificar e compartilhar. Quem distribuir uma versão modificada também precisa publicar o código-fonte dela
sob a mesma licença. Não há garantia.

A fonte JetBrains Mono (SIL Open Font License), os dados dos mapas (ver acima) e as bibliotecas incluídas têm suas próprias licenças.
