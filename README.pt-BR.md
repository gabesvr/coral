<div align="center">

<img src="media/coral.webp" width="440" alt="Coral, um caranguejo em pixels, andando e dançando por mundos de texturas diferentes">

# Coral

**Um caranguejo minúsculo que mora na sua área de trabalho do Linux.**<br>
Ele anda pela tela, se pendura no topo, dança com a sua música e faz companhia enquanto o Claude Code trabalha.

[English](README.md)

</div>

## O que ele faz

<img src="media/moods.gif" width="920" alt="Oito humores do Coral: digitando, pensando, tomando café, dançando de fone, comemorando, apaixonado, acenando e rindo">

- **Não para quieto.** Passeia pelos cantos, sobe, atravessa o topo da tela mão por mão e desce de guarda-chuva.
- **Trabalha quando o Claude Code trabalha.** Digita, pensa, toma café e joga confete quando termina.
- **Ouve a sua música.** Quando um tocador começa, ele põe o fone e vai dançar.
- **Repara em você.** Os olhos seguem o mouse e ele acena quando você chega perto (só no Hyprland).
- **Lê suas mensagens, se você deixar.** Reage a notificações do WhatsApp e do Telegram. Vem desligado.
- **Gosta de clique.** Um clique dá pulo, coração ou garras. Cinco seguidos deixam ele tonto. O botão direito põe para dormir.

## Instalar

Precisa de um compositor Wayland com layer-shell (testado no Hyprland) e do [Quickshell](https://quickshell.org/docs/guide/install-setup/) 0.3 ou mais novo. No Arch: `sudo pacman -S quickshell`

```sh
git clone https://github.com/gabesvr/coral ~/.local/share/coral
~/.local/share/coral/install.sh
coral
```

`coral stop` encerra, `coral toggle` esconde ou mostra e `coral help` lista o resto.

## Ajustes

Edite `~/.config/coral/config.json`; vale assim que você salva. Os principais:

- `"when": "claude"`: ele só aparece com o Claude aberto.
- `"messages": true`: reage ao WhatsApp e ao Telegram.
- `"dockWidth"`, `"barHeight"` e `"islandWidth"`: medidas da sua dock, barra ou ilha, para ele não andar por trás delas.

A lista completa e a parte de privacidade estão no [README em inglês](README.md#settings).

## Créditos

Feito por [Gabriel](https://github.com/gabesvr) com o Claude Code. Licença [MIT](LICENSE).

O Coral é um projeto de fã, não oficial, inspirado no caranguejinho do Claude Code. Não tem vínculo com a Anthropic nem aprovação dela.
