# Mods e Add-ons do Ludum Engine

A pasta de dados do usuário é `.ludumDare47/`, ao lado do executável no desktop e em `/storage/emulated/0/.ludumDare47/` no Android.

No Android, o projeto inclui `extension-androidtools` e declara as permissões de armazenamento. Na primeira inicialização, a engine solicita as permissões de mídia e, no Android 11 ou superior, abre a tela especial de **Acesso a todos os arquivos**. Depois de voltar dessa tela, a engine tenta novamente localizar e validar a pasta compartilhada. Se o acesso for negado, ela usa a pasta privada do aplicativo como fallback; nesse caso, mods colocados manualmente no armazenamento compartilhado não serão encontrados até conceder a permissão.

```text
.ludumDare47/
  mods/
    meu-mod/
      _polymod_meta.json
      data/
      images/
      songs/
      music/
      sounds/
  addons/
    meu-addon/
      data/
      images/
      songs/
      music/
      sounds/
```

## Mods

Somente um mod fica ativo por vez. O nome da pasta é o identificador usado por `Paths.setMod("meu-mod")`. O mod pode substituir arquivos originais mantendo o caminho relativo a `assets/`.

## Add-ons

Todos os add-ons ficam ativos ao mesmo tempo e não precisam de `_polymod_meta.json`. Add-ons são pesquisados em ordem alfabética.

## Prioridade

Para arquivos de assets, a ordem é:

1. Mod ativo.
2. Add-ons, em ordem alfabética.
3. Assets originais do jogo.

Arquivos ausentes no mod ativo são procurados nos add-ons e depois nos assets base. Pastas cujo nome começa com ponto são ignoradas.

## Metadados

Exemplo de `_polymod_meta.json`:

```json
{
  "title": "Meu Mod",
  "description": "Descrição do mod",
  "author": "Autor",
  "mod_version": "1.0.0",
  "api_version": "0.1.0"
}
```

## API

- `Paths.mods()`: lista os mods instalados.
- `Paths.listAddons()`: lista os add-ons ativos.
- `Paths.currentMod()`: retorna o mod ativo.
- `Paths.setMod(nome)`: troca o mod ativo e salva a escolha.
- `Paths.reload()`: atualiza a lista de pastas.
- `Paths.text/json/graphic/audio`: carregam arquivos respeitando a prioridade.
- `Paths.scriptSources(caminho)`: reúne o script do mod (ou base) e os scripts dos add-ons.

A leitura e a resolução de arquivos estão implementadas. A execução de scripts externos ainda precisa ser conectada ao runtime de scripting do jogo.
