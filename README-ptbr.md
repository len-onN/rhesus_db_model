# Modelagem em Grafo do Comportamento de Macacos Rhesus (`rhesus_db_model`)

> 🇺🇸 **Read in English:** An English version of this documentation is available in [README.md](./README.md).

Este repositório apresenta um modelo de banco de dados orientado a grafos (**Neo4j / Cypher**) projetado para registrar, consultar e validar o repertório comportamental (*ethos*) de uma família de macacos rhesus (*Macaca mulatta*), servindo como infraestrutura de dados tanto para **pesquisas etológicas** quanto para **sistemas de monitoramento automatizado baseados em Visão Computacional**.

O script principal ([`comportamento_modelo.cypher`](./comportamento_modelo.cypher)) define o esquema do grafo (restrições de integridade e índices), instancia os indivíduos do grupo familiar, mapeia os recursos ecológicos do ambiente e simula um ciclo diário completo de atividades e interações sociais georreferenciadas.

> 📄 **Resumo Expandido (Estudo de Caso):** Uma análise conceitual, lógica e metodológica detalhada deste modelo de banco de dados de grafos está disponível em [Resumo Expandido (PDF)](./docs/resumo_expandido_desenvolvimento_de_um_modelo_de_banco_de_dados_de_grafos_no_contexto_de_registros_comportamentais_de_macaca_mulatta.pdf).

---

## Sumário

1. [Base Conceitual e Arquitetura do Modelo](#1-base-conceitual-e-arquitetura-do-modelo)
2. [Dicionário de Dados (Nós, Relacionamentos e Índices)](#2-dicionário-de-dados-nós-relacionamentos-e-índices)
3. [Análise do Conjunto de Dados de Exemplo](#3-análise-do-conjunto-de-dados-de-exemplo)
4. [Considerações Analíticas e Possíveis Evoluções](#4-considerações-analíticas-e-possíveis-evoluções)
5. [Como Executar e Alimentar o Banco com Novos Dados](#5-como-executar-e-alimentar-o-banco-com-novos-dados)
6. [Consultas Cypher Úteis para Análise Etológica](#6-consultas-cypher-úteis-para-análise-etológica)
7. [Referências](#7-referências)

---

## 1. Base Conceitual e Arquitetura do Modelo

Em estudos comportamentais de primatas — e em sistemas de **Visão Computacional** que detectam interações em vídeo —, um evento raramente se resume a uma relação binária estática entre dois animais. Um único episódio pode envolver múltiplos indivíduos assumindo funções distintas (como um macho alfa emitindo um alarme que alerta simultaneamente toda a família), ocorrer em coordenadas geográficas específicas, ter início e duração bem definidos, interagir com elementos físicos do habitat e passar por auditoria posterior de pesquisadores.

Para representar essa dinâmica com alta fidelidade sobre um *Labeled Property Graph* (LPG), o banco adota o padrão de **Grafo Centrado em Eventos (Reificação de Eventos)**:

- Em vez de modelar comportamentos apenas como arestas diretas entre dois indivíduos — por exemplo, `(macacoA)-[:CATA]->(macacoB)` —, cada ocorrência comportamental é modelada como um **nó central de primeira classe (`:Comportamento`)**.
- Isso permite representar **relações *n*-árias** (ações coletivas ou direcionadas), anexar **dimensões espaço-temporais nativas** (`inicio`, `duracao`, `localizacao`), vincular **substratos e recursos ecológicos (`:Objeto`)** e desacoplar o evento registrado da **curadoria científica (`:Anotacao`)**.

### Diagrama do Esquema (Metamodelo)

```mermaid
flowchart LR
    M1["Macaco (Agente)"] -- "REALIZA {papel}" --> C["Comportamento (Evento)"]
    C -- "AFETA {efeito}" --> M2["Macaco (Receptor)"]
    C -- "ENVOLVE" --> O["Objeto (Recurso / Ambiente)"]
    C -- "TEM_ANOTACAO" --> A["Anotacao (Validação Científica)"]
```

### Pilares da Modelagem

1. **Agência, Direcionalidade e Coletividade**: A combinação das arestas direcionais `[:REALIZA]` e `[:AFETA]` diferencia interações **assimétricas** (catação, vocalização de alarme, contenção parental, liderança de deslocamento — distinguindo claramente ator e receptor) de atividades **simétricas/coletivas** (comer juntos, explorar território, brincar mutuamente, dormir), nas quais múltiplos indivíduos conectam-se ao evento via `[:REALIZA]`.
2. **Georreferenciamento Nativo**: Tanto os eventos (`:Comportamento`) quanto os recursos (`:Objeto`) utilizam o tipo espacial `point({latitude, longitude})` (WGS-84) do Neo4j com índices espaciais dedicados, viabilizando análises de uso do espaço, deslocamento e proximidade de recursos.
3. **Rastreabilidade Temporal Nativa (Zero Plugins)**: Os instantes de ocorrência utilizam o tipo nativo `datetime` (ISO 8601 em UTC) aliado à `duracao` inteira em minutos. Isso elimina dependências externas (como APOC), mantém os horários imediatamente legíveis na inspeção visual dos nós e permite tanto aritmética temporal nativa (`c.inicio + duration({minutes: c.duracao})`, `c.inicio.hour`) quanto extração direta de *epoch* (`c.inicio.epochMillis`) para integração com backends em Python, JavaScript, Java ou C#.
4. **Camada de Auditoria e Proveniência**: O nó `:Anotacao` separa a detecção do evento da validação por especialistas (`anotador`, `confianca`, `validado`, `observacoes`), suportando fluxos híbridos (como eventos inferidos automaticamente por Visão Computacional seguidos de validação humana, ou concordância entre múltiplos pesquisadores).

---

## 2. Dicionário de Dados (Nós, Relacionamentos e Índices)

### 2.1. Labels (Nós)

| Label | Descrição | Propriedades | Exemplo de Valores |
| :--- | :--- | :--- | :--- |
| **`Macaco`** | Indivíduo pertencente ao grupo familiar monitorado. | `id` *(String, Unique)*<br>`nome` *(String)*<br>`idade` *(Integer, anos)*<br>`sexo` *(String: `"M"` \| `"F"`)*<br>`hierarquia` *(String)*<br>`grupo_social` *(String, Indexed)* | `"PAI001"`, `"Chefe"`, `15`, `"M"`, `"alfa"`, `"G1"` |
| **`Comportamento`** | Evento etológico registrado em determinado instante e local. | `id` *(String, Unique)*<br>`tipo` *(String, Indexed)*<br>`inicio` *(DateTime ISO 8601, Indexed)*<br>`duracao` *(Integer, minutos)*<br>`localizacao` *(Point WGS-84, Point Index)* | `"C012"`, `"vocalização de alarme"`, `datetime("2023-10-01T14:00:00Z")`, `1`, `point({latitude: 27.1750, longitude: 78.0420})` |
| **`Objeto`** | Elemento físico do habitat, marco territorial ou fonte de alimento/água. | `id` *(String, Unique)*<br>`tipo_objeto` *(String)*<br>`localizacao` *(Point WGS-84, Point Index)* | `"OBJ007"`, `"bananas"`, `point({latitude: 27.1750, longitude: 78.0420})` |
| **`Anotacao`** | Registro de validação, confiança e notas de campo de um pesquisador. | `id` *(String, Unique)*<br>`tipo_comportamento` *(String)*<br>`validado` *(Boolean)*<br>`anotador` *(String)*<br>`data_anotacao` *(DateTime ISO 8601)*<br>`confianca` *(Float: `0.0`–`1.0`)*<br>`observacoes` *(String)* | `"ANN012"`, `"vocalização de alarme"`, `true`, `"pesquisador_2"`, `datetime("2023-10-01T20:10:00Z")`, `0.98`, `"Vocalização clara..."` |

### 2.2. Tipos de Relacionamentos (Arestas)

| Relacionamento | Direção | Propriedades | Semântica no Modelo |
| :--- | :--- | :--- | :--- |
| **`REALIZA`** | `(:Macaco) -> (:Comportamento)` | `papel` *(String)* | Define quem executa ou participa ativamente da ação (`"cuidador"`, `"cuidadora"`, `"explorador"`, `"exploradora"`, `"participante"`, `"jogador"`, `"descansando"`, `"sentinela"`, `"líder"`, `"iniciador"`, `"vigia"`). |
| **`AFETA`** | `(:Comportamento) -> (:Macaco)` | `efeito` *(String)* | Define os indivíduos receptores ou impactados pelo evento (`"recebendo cuidado"`, `"alertado"`, `"seguimento"`, `"limita distância"`). |
| **`ENVOLVE`** | `(:Comportamento) -> (:Objeto)` | *(nenhuma)* | Associa o comportamento ao recurso trófico, refúgio ou território utilizado. Opcional para interações puramente sociais/vocais. |
| **`TEM_ANOTACAO`** | `(:Comportamento) -> (:Anotacao)` | *(nenhuma)* | Conecta o episódio comportamental à anotação técnica de um pesquisador. |

### 2.3. Restrições de Integridade e Índices

- **Unicidade (`UNIQUE CONSTRAINTS`)**: Aplicadas sobre `id` em `:Macaco`, `:Comportamento`, `:Objeto` e `:Anotacao`, garantindo integridade referencial e comportamento de *upsert* idempotente nas cláusulas `MERGE ... SET`.
- **Índices de Busca (`INDEX` / Range)**:
  - `Comportamento(inicio)` — otimiza recortes de janelas temporais (`DateTime`) e ordenação cronológica.
  - `Comportamento(tipo)` — acelera agregações por categoria do etograma.
  - `Macaco(grupo_social)` — prepara o banco para escalar para múltiplos bandos (`G1`, `G2`, etc.).
- **Índices Geoespaciais (`POINT INDEX`)**:
  - `Comportamento(localizacao)` e `Objeto(localizacao)` — habilitam consultas espaciais eficientes por raio e distância.

---

## 3. Análise do Conjunto de Dados de Exemplo

O arquivo [`comportamento_modelo.cypher`](./comportamento_modelo.cypher) simula **24 horas do cotidiano ecológico e social** de uma família de 4 integrantes (`grupo_social: "G1"`) em **01 de outubro de 2023**, utilizando coordenadas geográficas simuladas situadas no norte da Índia (`27.1750° N – 27.1766° N`, `78.0420° E – 78.0441° E`, habitat tradicional de populações de *Macaca mulatta*).

### 3.1. Estrutura Familiar (`grupo_social: "G1"`)

| ID | Nome | Sexo | Idade | Hierarquia | Perfil Comportamental nos Dados |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `PAI001` | **Chefe** | M | 15 anos | `alfa` | Inicia catação matinal na parceira, atua como sentinela em situação de risco, lidera deslocamento territorial e emite vocalização de contenção para proteger os filhotes. |
| `MAE002` | **Rainha** | F | 12 anos | `beta` | Recebe catação matinal do macho alfa, acompanha o forrageamento/deslocamento e exerce cuidado maternal direto (catação pós-brincadeira no filhote). |
| `FIL003` | **Pipoca** | M | 4 anos | `subordinado` | Jovem ativo em brincadeiras sociais (iniciador de perseguição lúdica), alvo de vigilância paterna e receptor de catação materna. |
| `FIL004` | **Luna** | F | 3 anos | `subordinado` | Jovem parceira constante de brincadeiras do irmão, acompanha o grupo nas refeições, deslocamentos e alertas. |

### 3.2. Recursos e Marcos do Ambiente (`8 Objetos`)

Os objetos dividem-se espacialmente em duas zonas distantes cerca de **250 metros** entre si:

- **Núcleo Base / Sítio de Dormida (`~27.1750, 78.0420`)**:
  - `OBJ003` (*árvore com frutas*), `OBJ005` (*sombra de árvore*), `OBJ007` (*bananas*) e `OBJ008` (*folhas tenras*, em `27.1751, 78.0422`).
- **Zona de Deslocamento / Território Alternativo (`~27.1760–27.1766, 78.0430–78.0441`)**:
  - `OBJ002` (*água*), `OBJ004` (*pedra*), `OBJ006` (*território alternativo*) e `OBJ009` (*insetos no solo*).

### 3.3. Linha do Tempo Reconstruída (`16 Comportamentos` e `8 Anotações`)

| Horário (UTC) | Duração | ID | Tipo | Agentes (`REALIZA`) | Receptores (`AFETA`) | Objeto (`ENVOLVE`) | Anotação (`confianca`) |
| :---: | :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **06:30** | 15 min | `C004` | `catação` | Chefe (*cuidador*) | Rainha (*recebendo cuidado*) | `OBJ003` (árvore) | — |
| **07:00** | 45 min | `C005` | `explorar` | Grupo todo (*explorador/a*) | — | `OBJ003` (árvore) | — |
| **08:00** | 20 min | `C001` | `comer` | Grupo todo (*participante*) | — | `OBJ007` (bananas) | — |
| **08:20** | 30 min | `C006` | `brincar` | Pipoca, Luna (*jogador*) | — | `OBJ005` (sombra) | — |
| **12:30** | 25 min | `C002` | `comer` | Grupo todo (*participante*) | — | `OBJ008` (folhas) | — |
| **13:00** | 30 min | `C010` | `descansar` | Chefe, Rainha (*descansando*) | — | `OBJ003` (árvore) | `ANN010` (`0.95`, pesq. 1) |
| **13:00** | 30 min | `C011` | `brincar` | Pipoca, Luna (*jogador*) | — | `OBJ003` (árvore) | `ANN011` (`0.92`, pesq. 1) |
| **14:00** | 1 min | `C012` | `vocalização de alarme` | Chefe (*sentinela*) | Rainha, Pipoca, Luna (*alertado*) | — | `ANN012` (`0.98`, pesq. 2) |
| **14:05** | 5 min | `C013` | `liderar deslocamento` | Chefe (*líder*) | Rainha, Pipoca, Luna (*seguimento*) | — | `ANN013` (`0.97`, pesq. 1) |
| **14:10** | 110 min | `C014` | `explorar` | Grupo todo (*explorador/a*) | — | `OBJ006` (território alt.) | `ANN014` (`0.93`, pesq. 2) |
| **15:00** | 20 min | `C017` | `brincadeira de perseguição` | Pipoca (*iniciador*), Luna (*participante*) | — | — | `ANN017` (`0.91`, pesq. 1) |
| **15:21** | 1 min | `C018` | `vocalização de contenção` | Chefe (*vigia*) | Pipoca, Luna (*limita distância*) | — | `ANN018` (`0.96`, pesq. 2) |
| **15:30** | 15 min | `C019` | `catação` | Rainha (*cuidadora*) | Pipoca (*recebendo cuidado*) | `OBJ004` (pedra) | `ANN019` (`0.99`, pesq. 1) |
| **17:00** | 5 min | `C015` | `hidratar-se` | Grupo todo (*participante*) | — | `OBJ002` (água) | — |
| **17:30** | 30 min | `C003` | `comer` | Grupo todo (*participante*) | — | `OBJ009` (insetos) | — |
| **18:30** | 720 min | `C016` | `dormir` | Grupo todo (*participante*) | — | `OBJ005` (sombra) | — |

### 3.4. Destaques Etológicos Capturados pelo Exemplo

- **Variação Dietética Circadiana**: O grupo transita de frutos energéticos pela manhã (`bananas`, `C001`), para folivoria ao meio-dia (`folhas tenras`, `C002`) e forrageamento proteico/insetívoro no fim da tarde (`insetos no solo`, `C003`), refletindo a plasticidade alimentar dos macacos rhesus.
- **Simultaneidade por Faixa Etária (`13:00`)**: Os eventos `C010` e `C011` ocorrem exatamente no mesmo horário e local (`OBJ003`), separando adultos em repouso pós-prandial dos jovens em atividade lúdica.
- **Sobreposição e Encadeamento Causal (`14:00–16:00`)**:
  1. Um estímulo de risco gera `C012` (*vocalização de alarme* às 14:00) -> desencadeia `C013` (*liderar deslocamento* às 14:05) -> leva à ocupação do *território alternativo* em `C014` (*explorar*, das 14:10 às 16:00).
  2. **Aninhados dentro da janela de `C014`**, os filhotes iniciam uma perseguição (`C017`, das 15:00 às 15:20); um minuto após o fim da corrida (`15:21`), o pai emite uma *vocalização de contenção* (`C018`) para evitar que se afastem em área menos familiar, seguida às `15:30` pela *catação maternal* (`C019`), que reduz a tensão e reforça o vínculo afiliativo.
- **Cobertura Parcial de Anotações**: Metade dos eventos (8 de 16) possui nós `:Anotacao` (registrados à noite, entre `20:00Z` e `20:35Z`, por `pesquisador_1` e `pesquisador_2`), ilustrando um fluxo realista em que eventos de rotina podem aguardar triagem enquanto interações sociais críticas já foram auditadas.

---

## 4. Considerações Analíticas e Possíveis Evoluções

A ontologia fundamental estabelecida no script permite que o banco cresça primariamente pelo **povoamento contínuo de novos nós e arestas** conforme novas observações de campo ou detecções por Visão Computacional são registradas, sem exigir reestruturações de esquema. Caso o projeto seja estendido em trabalhos futuros, destacam-se três frentes naturais de refinamento:

1. **Tipificação e Vocabulário Controlado em `papel`**: Atualmente coexistem flexões de gênero como `"explorador"` / `"exploradora"` e `"cuidador"` / `"cuidadora"`. Padronizar rótulos invariantes (ex.: `"explorador"`, `"cuidador"`) simplifica agregações estatísticas em Cypher sem exigir filtros compostos, uma vez que o sexo biológico já consta em `Macaco.sexo`.
2. **Relações Sociais e Genealógicas Diretas entre Indivíduos**: Grupos de *Macaca mulatta* possuem rica expressividade social, organizando-se fortemente em matrilinhagens e hierarquias de dominância (Altmann, 1962; Hill, 1990). Adicionar arestas estruturais opcionais entre indivíduos — como `(:Macaco)-[:PARENTE_DE {grau: ...}]->(:Macaco)` ou `(:Macaco)-[:DOMINA]->(:Macaco)` — permitirá cruzar parentesco direto com frequência de catação e alianças.
3. **Encadeamento Explícito entre Eventos (`[:DESENCADEIA]`)**: Para análises de sequências comportamentais (ex.: alarme -> deslocamento -> exploração, ou brincadeira -> contenção -> catação), criar relacionamentos opcionais `(:Comportamento)-[:DESENCADEIA]->(:Comportamento)` facilita consultas de causalidade sem depender apenas de janelas de proximidade temporal.

---

## 5. Como Executar e Alimentar o Banco com Novos Dados

### 5.1. Pré-requisitos e Carga Inicial

Como o script utiliza exclusivamente tipos nativos do Cypher (`datetime` e `point`), **não é necessário instalar nenhum plugin externo** (como APOC). Ele pode ser executado diretamente em qualquer instância **Neo4j 5.x ou 2025.x+**:

- **Na nuvem (mais rápido para demonstração)**: crie uma instância gratuita no [Neo4j AuraDB Free](https://neo4j.com/cloud/aura-free/) ou no [Neo4j Sandbox](https://sandbox.neo4j.com/), abra o *Query / Neo4j Browser*, cole o conteúdo de [`comportamento_modelo.cypher`](./comportamento_modelo.cypher) e execute.
- **Via Docker local**:
  ```bash
  docker run -d \
    --name neo4j-rhesus \
    -p 7474:7474 -p 7687:7687 \
    -e NEO4J_AUTH=neo4j/senha_segura \
    neo4j:2025.05.0
  ```
- **Via linha de comando (`cypher-shell`)**:
  ```bash
  cypher-shell -u neo4j -p senha_segura -f comportamento_modelo.cypher
  ```
  > O script utiliza `IF NOT EXISTS` (para *constraints* e índices) e `MERGE ... SET` (para nós e relacionamentos), atuando como um **upsert idempotente**: pode ser reexecutado quantas vezes for necessário para criar ou atualizar propriedades sem duplicar registros.

---

### 5.2. Convenções para Inserção de Novos Dados

Ao alimentar o banco com novos registros, mantenha as seguintes convenções:

- **Identificadores únicos (`id`)**:
  - `:Macaco` -> prefixos semânticos ou sequenciais (ex.: `MAC005`, `FIL005`).
  - `:Objeto` -> `OBJ010`, `OBJ011`, ...
  - `:Comportamento` -> `C020`, `C021`, ...
  - `:Anotacao` -> `ANN020` (ou `ANN020_P1` caso múltiplos pesquisadores anotem o mesmo evento `C020`).
- **Tipos e unidades de medida**:
  - `inicio` e `data_anotacao`: tipo nativo `datetime` no formato ISO 8601 com fuso explícito (ex.: `datetime("2023-10-02T07:15:00Z")`).
  - `duracao`: número inteiro (`Integer`) em **minutos**.
  - `localizacao`: coordenadas decimais WGS-84 via `point({latitude: <lat>, longitude: <lon>})`.
  - `confianca`: número decimal (`Float`) entre `0.0` e `1.0`.

---

### 5.3. Templates Cypher para Inserção Unitária

#### A. Cadastrar um novo indivíduo (`:Macaco`)

```cypher
MERGE (m:Macaco {id: "FIL005"})
  SET m.nome = "Caju",
      m.idade = 1,
      m.sexo = "M",
      m.hierarquia = "subordinado",
      m.grupo_social = "G1";
```

#### B. Cadastrar um novo objeto ou recurso ambiental (`:Objeto`)

```cypher
MERGE (o:Objeto {id: "OBJ010"})
  SET o.tipo_objeto = "galho alto de observação",
      o.localizacao = point({latitude: 27.1753, longitude: 78.0423});
```

#### C. Registrar um novo evento comportamental (`:Comportamento`)

Exemplo registrando uma interação direcionada (a mãe carregando o novo filhote até o galho):

```cypher
// 1. Criar ou atualizar o nó do evento comportamental
MERGE (c:Comportamento {id: "C020"})
  SET c.tipo = "transporte dorsal",
      c.inicio = datetime("2023-10-02T07:15:00Z"),
      c.duracao = 10,
      c.localizacao = point({latitude: 27.1753, longitude: 78.0423});

// 2. Conectar agentes ativos, indivíduos afetados e objeto envolvido
MATCH (mae:Macaco {id: "MAE002"}),
      (filhote:Macaco {id: "FIL005"}),
      (c:Comportamento {id: "C020"}),
      (galho:Objeto {id: "OBJ010"})
MERGE (mae)-[:REALIZA {papel: "cuidadora"}]->(c)
MERGE (c)-[:AFETA {efeito: "transportado"}]->(filhote)
MERGE (c)-[:ENVOLVE]->(galho);
```

#### D. Registrar uma anotação científica (`:Anotacao`)

```cypher
MERGE (a:Anotacao {id: "ANN020"})
  SET a.tipo_comportamento = "transporte dorsal",
      a.validado = true,
      a.anotador = "pesquisador_1",
      a.data_anotacao = datetime("2023-10-02T19:00:00Z"),
      a.confianca = 0.97,
      a.observacoes = "Transporte típico de infante durante deslocamento matinal";

MATCH (c:Comportamento {id: "C020"}), (a:Anotacao {id: "ANN020"})
MERGE (c)-[:TEM_ANOTACAO]->(a);
```

---

### 5.4. Ingestão em Lote via Planilha CSV (`LOAD CSV`)

Para importar registros tabulares gerados em campo ou por pipelines de Visão Computacional, coloque o arquivo `eventos.csv` no diretório `import/` do Neo4j com o seguinte formato:

```csv
comportamento_id,tipo,inicio_iso,duracao_min,lat,lon,ator_id,papel,alvo_id,efeito,objeto_id
C021,catação,2023-10-02T08:00:00Z,12,27.1750,78.0420,MAE002,cuidadora,FIL004,recebendo cuidado,OBJ003
C022,comer,2023-10-02T08:30:00Z,20,27.1750,78.0420,FIL004,participante,,,OBJ007
```

Em seguida, execute a query de carga idempotente (suportando campos opcionais `alvo_id` e `objeto_id`):

```cypher
LOAD CSV WITH HEADERS FROM 'file:///eventos.csv' AS row
MERGE (c:Comportamento {id: row.comportamento_id})
  SET c.tipo = row.tipo,
      c.inicio = datetime(row.inicio_iso),
      c.duracao = toInteger(row.duracao_min),
      c.localizacao = point({latitude: toFloat(row.lat), longitude: toFloat(row.lon)})

WITH c, row
MATCH (ator:Macaco {id: row.ator_id})
MERGE (ator)-[:REALIZA {papel: row.papel}]->(c)

WITH c, row
CALL {
  WITH c, row
  MATCH (alvo:Macaco {id: row.alvo_id})
  WHERE row.alvo_id IS NOT NULL AND row.alvo_id <> ""
  MERGE (c)-[:AFETA {efeito: row.efeito}]->(alvo)
}
CALL {
  WITH c, row
  MATCH (obj:Objeto {id: row.objeto_id})
  WHERE row.objeto_id IS NOT NULL AND row.objeto_id <> ""
  MERGE (c)-[:ENVOLVE]->(obj)
};
```

---

## 6. Consultas Cypher Úteis para Análise Etológica

### 6.1. Reconstruir a linha do tempo completa com cálculo de término (Etograma Diário)

```cypher
MATCH (m:Macaco)-[r:REALIZA]->(c:Comportamento)
OPTIONAL MATCH (c)-[af:AFETA]->(alvo:Macaco)
OPTIONAL MATCH (c)-[:ENVOLVE]->(obj:Objeto)
RETURN c.inicio AS inicio,
       c.inicio + duration({minutes: c.duracao}) AS fim,
       c.id AS id,
       c.tipo AS comportamento,
       c.duracao AS duracao_min,
       collect(DISTINCT m.nome + " (" + r.papel + ")") AS agentes,
       collect(DISTINCT alvo.nome + " (" + af.efeito + ")") AS afetados,
       obj.tipo_objeto AS recurso
ORDER BY c.inicio ASC;
```

### 6.2. Orçamento de Atividades (*Time / Activity Budget*) por Indivíduo

```cypher
MATCH (m:Macaco)-[:REALIZA]->(c:Comportamento)
RETURN m.nome AS individuo,
       m.hierarquia AS hierarquia,
       c.tipo AS atividade,
       count(c) AS ocorrencias,
       sum(c.duracao) AS minutos_totais
ORDER BY m.nome, minutos_totais DESC;
```

### 6.3. Rede Social de Interações Direcionadas (Ator -> Receptor)

```cypher
MATCH (origem:Macaco)-[r:REALIZA]->(c:Comportamento)-[af:AFETA]->(destino:Macaco)
RETURN origem.nome AS agente,
       c.tipo AS interacao,
       r.papel AS papel_agente,
       destino.nome AS receptor,
       af.efeito AS efeito_receptor,
       count(c) AS frequencia
ORDER BY frequencia DESC;
```

### 6.4. Padrões Territoriais: Exploradores de um local e múltiplos comportamentos no mesmo recurso

```cypher
// Indivíduos que exploraram o território alternativo e por quanto tempo
MATCH (m:Macaco)-[:REALIZA]->(c:Comportamento {tipo: "explorar"})-[:ENVOLVE]->(o:Objeto {tipo_objeto: "território alternativo"})
RETURN m.nome AS macaco, c.duracao AS duracao_min;
```

```cypher
// Indivíduos que realizaram mais de um tipo distinto de comportamento em um mesmo objeto/local
MATCH (m:Macaco)-[:REALIZA]->(c1:Comportamento)-[:ENVOLVE]->(o:Objeto),
      (m)-[:REALIZA]->(c2:Comportamento)-[:ENVOLVE]->(o)
WHERE c1.tipo <> c2.tipo AND elementId(c1) < elementId(c2)
RETURN m.nome AS macaco,
       o.tipo_objeto AS local,
       collect(DISTINCT c1.tipo + " / " + c2.tipo) AS tipos_distintos;
```

### 6.5. Fila de Curadoria: Eventos Pendentes de Anotação Científica

```cypher
MATCH (c:Comportamento)
WHERE NOT (c)-[:TEM_ANOTACAO]->(:Anotacao)
RETURN c.id AS id,
       c.inicio AS horario,
       c.tipo AS tipo,
       c.duracao AS duracao_min
ORDER BY c.inicio ASC;
```

### 6.6. Análise Geoespacial: Comportamentos em um raio de 100 metros da fonte de água

```cypher
MATCH (agua:Objeto {id: "OBJ002"}), (c:Comportamento)
WITH agua, c, round(point.distance(c.localizacao, agua.localizacao), 1) AS distancia_metros
WHERE distancia_metros <= 100
RETURN c.id AS id,
       c.tipo AS comportamento,
       distancia_metros
ORDER BY distancia_metros ASC;
```

---

## 7. Referências

### Etologia e Comportamento Social de *Macaca mulatta*

- **ADHIKARI, Ramchandra.** Ethogram and time budgeting of rhesus monkey *Macaca mulatta* (Zimmermann, 1789) in Ramdhuni forest, Nepal. *Journal of Research and Development*, v. 6, n. 1, p. 39–50, maio 2023. DOI: https://doi.org/10.3126/jrdn.v6i01.55238.
- **ALTMANN, Stuart A.** A field study of the sociobiology of rhesus monkeys, *Macaca mulatta*. *Annals of the New York Academy of Sciences*, v. 102, p. 338–435, 1962.
- **HILL, David A.** Social relationships between adult male and female rhesus macaques: II. non-sexual affiliative behaviour. *Primates*, v. 31, n. 1, p. 33–50, jan. 1990. DOI: https://doi.org/10.1007/BF02382930.
- **ROBINSON, Lauren M. et al.** Rhesus macaque personality, dominance, behavior, and health. *American Journal of Primatology*, v. 80, n. 2, e22739, fev. 2018. DOI: https://doi.org/10.1002/ajp.22739.

### Teoria dos Grafos, Bancos de Dados de Grafos e Ciência de Dados Biológicos

- **CHOI, Byron et al.** Data engineering in graph databases. In: GELENBE, E. et al. (Ed.). *Computer and Information Sciences*. Dordrecht: Springer, 2010. (Lecture Notes in Electrical Engineering, v. 62). DOI: https://doi.org/10.1007/978-90-481-9794-1_26.
- **DIESTEL, Reinhard.** *Graph Theory*. 2nd ed. Springer-Verlag, 2000.
- **MAZEIN, I. et al.** Graph databases in systems biology: a systematic review. *Briefings in Bioinformatics*, v. 25, n. 6, 2024.
- **NEO4J.** *Cypher: Neo4j’s declarative query language*. Disponível em: https://neo4j.com/docs/cypher/.
- **ROBINSON, Ian; WEBBER, Jim; EIFREM, Emil.** *Graph Databases*. 2nd ed. O’Reilly Media, 2015.
- **VICKNAIR, Chad et al.** A comparison of a graph database and a relational database: a data provenance perspective. In: *Proceedings of the 48th Annual Southeast Regional Conference (ACMSE ’10)*. New York: ACM, 2010. DOI: https://doi.org/10.1145/1900008.1900067.
