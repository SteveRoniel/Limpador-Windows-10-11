# Limpeza e Otimização do Windows 10/11

Script em lote (`.bat`) que limpa arquivos temporários e caches, libera espaço em disco, otimiza a unidade C: e pode rodar sozinho em um horário agendado (madrugada ou noite).

Não usa programas de terceiros, não mexe no registro e não desativa serviços do Windows.

---

## Sumário

- [Para que serve](#para-que-serve)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Como usar](#como-usar)
- [O que o script faz](#o-que-o-script-faz)
- [O que o script NÃO faz](#o-que-o-script-não-faz)
- [Pontos de restauração](#pontos-de-restauração)
- [Limpeza automática agendada](#limpeza-automática-agendada)
- [Cuidados importantes](#cuidados-importantes)
- [Arquivos e locais usados](#arquivos-e-locais-usados)
- [Solução de problemas](#solução-de-problemas)
- [Como desinstalar](#como-desinstalar)
- [Perguntas frequentes](#perguntas-frequentes)
- [Aviso legal](#aviso-legal)

---

## Para que serve

Com o tempo, o Windows acumula arquivos que ninguém mais usa: temporários de programas, downloads de atualizações antigas, miniaturas, relatórios de erro, cache de navegadores e componentes substituídos. Isso ocupa espaço e, em discos quase cheios, pode deixar o computador mais lento.

O script:

- **libera espaço em disco** (geralmente de alguns GB a dezenas de GB);
- **otimiza o disco** (TRIM em SSD, desfragmentação em HD);
- **limpa o cache de DNS**, o que pode resolver alguns problemas de conexão;
- **pode ser agendado** para rodar sozinho, sem você precisar lembrar.

> **Expectativa realista:** a limpeza libera espaço e pode dar uma melhora leve de desempenho. Ela não transforma um PC antigo em um PC novo. Para ganhos grandes, veja [Perguntas frequentes](#perguntas-frequentes).

---

## Requisitos

- Windows 10 ou Windows 11.
- Conta com **permissão de administrador** (o script pede elevação sozinho).
- PowerShell (já incluído no Windows).
- Para o modo agendado: o PC **ligado** e com o seu usuário **logado** no horário.

---

## Instalação

1. Crie uma pasta fixa, por exemplo `C:\Scripts`.
2. Salve o código em `C:\Scripts\limpeza.bat`. No Bloco de Notas, em "Tipo", escolha **Todos os arquivos**.
3. Dê dois cliques no arquivo.

> **Importante:** não mude o arquivo de lugar depois de criar o agendamento. A tarefa agendada aponta para o caminho exato do arquivo. Se mover, remova e recrie o agendamento.

---

## Como usar

Ao abrir, o script verifica se está como administrador. Se não estiver, o Windows exibe o pedido de permissão (UAC). Se você negar, o script avisa e encerra.

Depois aparece o menu:

| Opção | Ação |
|---|---|
| **1** | Limpar e otimizar agora (modo manual) |
| **2** | Agendar limpeza automática |
| **3** | Remover o agendamento |
| **4** | Sair |

### Modo manual (opção 1)

Pede confirmação e executa a limpeza. **Feche navegadores e programas antes**, senão parte do cache não será apagada. Ao final, mostra o espaço liberado e oferece reiniciar o computador.

### Modo automático (`/auto`)

É o modo usado pela tarefa agendada. Você também pode testá-lo manualmente pelo prompt de comando:

```
limpeza.bat /auto
```

Veja os detalhes em [Limpeza automática agendada](#limpeza-automática-agendada).

---

## O que o script faz

| Etapa | Descrição |
|---|---|
| 0 | *(somente no modo automático)* Fecha os programas abertos |
| 1 | Verifica o último ponto de restauração e cria outro só se tiver 7 dias ou mais |
| 2 | Apaga arquivos temporários do usuário (`%TEMP%`) |
| 3 | Apaga arquivos temporários do sistema (`C:\Windows\Temp`) |
| 4 | Para os serviços de atualização, apaga o cache de downloads do Windows Update e reinicia os serviços |
| 5 | Remove miniaturas, relatórios de erro (WER) e logs antigos do CBS |
| 6 | Limpa o **cache** do Chrome, Edge e Firefox |
| 7 | Esvazia a Lixeira |
| 8 | Limpa o cache de DNS |
| 9 | Ativa o plano de energia **Alto desempenho**, apenas em desktops |
| 10 | Otimiza o disco C: (TRIM em SSD ou desfragmentação em HD) |
| 11 | Remove componentes antigos do Windows com `DISM /StartComponentCleanup` |

Ao final, o script mostra o espaço livre **antes e depois** e grava essas informações em um log.

---

## O que o script NÃO faz

- Não altera o registro do Windows.
- Não desativa serviços nem telemetria.
- Não remove aplicativos da Microsoft.
- Não apaga senhas, histórico, favoritos ou cookies dos navegadores (somente o cache).
- Não apaga documentos, fotos, downloads ou qualquer arquivo pessoal.
- Não reinicia o computador sem a sua confirmação.

---

## Pontos de restauração

Para evitar encher o disco com pontos de restauração, o script **analisa o mais recente** antes de criar outro:

- Se tiver **menos de 7 dias**, não cria um novo.
- Se tiver **7 dias ou mais**, ou se não houver nenhum, tenta criar um.

Detalhes que valem saber:

- O script **não ativa** a Proteção do Sistema. Se ela estiver desligada, nenhum ponto será criado (a etapa falha silenciosamente).
- O Windows, por padrão, limita a criação a **um ponto a cada 24 horas**. Se houver um muito recente, o novo pode não ser criado, e isso é normal.
- Para limitar o espaço usado pelos pontos, rode no CMD como administrador:

```
vssadmin resize shadowstorage /for=C: /on=C: /maxsize=5%
```

Quando o limite é atingido, o Windows apaga os pontos mais antigos automaticamente. Ajuste o percentual conforme o tamanho do seu disco.

---

## Limpeza automática agendada

### Como agendar

1. Abra o script e escolha a opção **2**.
2. Informe o horário no formato `HH:MM`, em 24 horas (ex.: `03:00`).
3. Escolha a frequência: **Diária** ou **Semanal**. Na semanal, escolha também o dia.

O script cria uma tarefa no Agendador de Tarefas do Windows chamada **`LimpezaAutomaticaWindows`**, com privilégios elevados e só para o seu usuário.

### O que acontece no horário marcado

1. Aparece uma janela com **contagem regressiva de 10 segundos**.
2. Para **cancelar**, pressione **C** durante a contagem. A limpeza é pulada e tenta de novo no próximo horário agendado.
3. Terminada a contagem, o script **pede a todos os programas com janela que fechem normalmente**.
4. Após 10 segundos, o que continuar aberto é **encerrado à força**.
5. A limpeza roda e a janela se fecha sozinha ao final. O computador **não é reiniciado**.

Programas essenciais do sistema (Explorer, Terminal, barra de tarefas etc.) são preservados na hora de fechar os aplicativos.

### Limitações do agendamento

- O PC precisa estar **ligado e com o seu usuário logado** no horário. É isso que permite a contagem aparecer. Se estiver desligado ou deslogado, a limpeza não acontece naquele dia.
- Em **notebooks**, o Windows pode não executar tarefas na bateria. Deixe na tomada ou ajuste em `taskschd.msc` → tarefa `LimpezaAutomaticaWindows` → aba **Condições**.
- Se o computador estiver bloqueado, a tarefa roda normalmente, mas você não verá a contagem.

---

## Cuidados importantes

### Perda de trabalho não salvo
O modo automático **encerra programas à força** após 10 segundos. Documentos, planilhas, jogos, downloads e renderizações em andamento podem ser **perdidos**. Escolha um horário em que você tenha certeza de que não estará usando o computador, e salve tudo antes de dormir.

### Processos longos
Não use o modo automático se houver tarefas longas que não podem ser interrompidas: downloads grandes, backups, renderização de vídeo, treinamentos, servidores locais ou jogos com servidor próprio.

### Fechamento de programas em segundo plano
Apenas programas com janela visível são fechados. Programas que rodam sem janela (por exemplo, serviços e alguns clientes de sincronização) não são alvo do fechamento.

### Cache dos navegadores
- O cache só é limpo no perfil **Default** do Chrome e do Edge, e em todos os perfis do Firefox.
- Na primeira navegação depois da limpeza, as páginas podem carregar um pouco mais devagar, porque o cache será recriado.
- Navegadores abertos travam parte dos arquivos, então feche-os antes no modo manual.

### Limpeza de componentes do Windows
A etapa 11 remove versões antigas de componentes que já foram substituídas por atualizações. Isso libera espaço, mas pode **limitar a possibilidade de desinstalar atualizações recentes**. A operação é oficial e segura, e pode **demorar vários minutos**.

### Plano de energia
Em desktops, o script ativa o plano **Alto desempenho**, que consome um pouco mais de energia. Em notebooks, o plano atual é mantido para não gastar bateria. Em alguns computadores com Windows 11, o plano Alto desempenho pode não existir, e o script tenta recriá-lo.

### Antivírus
Alguns antivírus podem alertar sobre scripts `.bat` que apagam arquivos e criam tarefas agendadas. Isso é um falso positivo comum. Leia o código (ele é texto simples) antes de executar e só autorize se estiver de acordo.

### Teste antes de agendar
Rode uma vez o modo manual (opção 1) e, depois, o modo automático (`limpeza.bat /auto`), para ver o comportamento antes de deixá-lo sozinho.

### Backup
Faça backup dos seus arquivos importantes de forma independente. O ponto de restauração protege configurações do sistema, **não** seus documentos pessoais.

---

## Arquivos e locais usados

| Item | Local |
|---|---|
| Script | Onde você salvou (ex.: `C:\Scripts\limpeza.bat`) |
| Log | `C:\ProgramData\LimpezaWindows\limpeza.log` |
| Tarefa agendada | `LimpezaAutomaticaWindows` (Agendador de Tarefas) |

Cada execução grava uma linha no log, com data, hora, modo (manual ou automático) e espaço livre antes e depois:

```
13/12/2026 03:00:12 - Modo: auto - Livre antes: 42,10 GB - depois: 51,75 GB
```

---

## Solução de problemas

| Problema | Solução |
|---|---|
| "Permissão negada" ao abrir | Você recusou o UAC. Abra de novo e clique em **Sim**. |
| A janela fecha rápido ao abrir | Execute pelo CMD (como administrador) para ver as mensagens de erro. |
| O agendamento não foi criado | Confirme que está como administrador e que o horário está no formato `HH:MM`. |
| A limpeza agendada não rodou | O PC estava desligado/deslogado, ou em bateria. Veja `taskschd.msc` → aba **Histórico**. |
| Pouco espaço liberado | Normal em PCs recém-limpos. Veja o log para comparar antes e depois. |
| Ponto de restauração não criado | A Proteção do Sistema está desligada ou há um ponto com menos de 24 horas. |
| Caracteres estranhos na tela | O script usa texto sem acentos de propósito. Se ocorrer, salve o arquivo como ANSI ou UTF-8. |
| A tarefa parou depois de mover o arquivo | Remova o agendamento (opção 3) e crie de novo pelo novo local. |

---

## Como desinstalar

1. Abra o script e escolha a opção **3** (Remover agendamento).
   Alternativa pelo CMD (como administrador):
   ```
   schtasks /delete /tn "LimpezaAutomaticaWindows" /f
   ```
2. Apague o arquivo `limpeza.bat`.
3. *(Opcional)* Apague a pasta de logs: `C:\ProgramData\LimpezaWindows`.

O script não instala nada no sistema, então não há mais o que remover.

---

## Perguntas frequentes

**É seguro?**
O script usa apenas ferramentas nativas do Windows (`del`, `schtasks`, `DISM`, PowerShell) e só apaga arquivos temporários e caches. Mesmo assim, como qualquer script que apaga arquivos, o uso é por sua conta. Leia o código antes de executar.

**Com que frequência devo rodar?**
Uma vez por semana costuma ser suficiente. Rodar todo dia traz pouco benefício e faz os navegadores recriarem o cache o tempo todo.

**Posso mudar a tolerância de 7 dias do ponto de restauração?**
Sim. No código, na sub-rotina `:ponto_restauracao`, altere o número em `if ($age -lt 7)`.

**Posso mudar o tempo da contagem (10 segundos)?**
Sim. Na seção `:auto`, altere `set "SEG=10"`. O tempo de espera para o fechamento forçado dos programas fica na sub-rotina `:fechar_programas`, em `Start-Sleep -Seconds 10`.

**Posso proteger algum programa para que nunca seja fechado?**
Sim. Na sub-rotina `:fechar_programas`, adicione o nome do processo (sem `.exe`) à lista `$ignorar`.

**O PC continua lento. E agora?**
Os maiores ganhos vêm de:
- trocar o **HD por um SSD** (a melhoria mais significativa possível);
- desativar programas desnecessários na **inicialização** (`Ctrl + Shift + Esc` → aba Inicializar);
- aumentar a **memória RAM**, se tiver 4 GB ou menos;
- desinstalar programas que você não usa;
- verificar o sistema com `sfc /scannow` e `DISM /Online /Cleanup-Image /RestoreHealth`;
- fazer uma varredura de malware.

---

## Aviso legal

Este script é fornecido **"como está"**, sem garantias de qualquer tipo. O uso é de inteira responsabilidade do usuário. O autor não se responsabiliza por perda de dados, trabalho não salvo ou qualquer dano decorrente do uso. Mantenha backups atualizados.
