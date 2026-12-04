# Graph Database Modeling of Rhesus Macaque Behavior (`rhesus_db_model`)

> 🇧🇷 **Prefere ler em português?** A versão completa desta documentação em português está disponível em [README-ptbr.md](./README-ptbr.md).

This repository presents a **Neo4j / Cypher** graph database model designed to record, query, and scientifically validate the behavioral repertoire (*ethos*) of a family group of rhesus macaques (*Macaca mulatta*). It serves as a flexible data foundation both for **ethological research** and for **automated wildlife monitoring systems powered by Computer Vision**.

The core script ([`comportamento_modelo.cypher`](./comportamento_modelo.cypher)) defines the graph schema (uniqueness constraints and indexes), instantiates the individuals in the family group, maps environmental resources, and simulates a complete 24-hour cycle of georeferenced activities and social interactions.

> 📄 **Extended Abstract (Case Study):** A detailed conceptual, logical, and methodological discussion of this graph database model is available in [Extended Abstract (PDF)](./docs/extended_abstract_development_of_a_graph_database_model_for_behavioral_records_of_macaca_mulatta.pdf).

> **Note on Schema Identifiers:** Node labels, relationship types, and property values in the Cypher script are written in Portuguese (e.g., `:Macaco`, `:Comportamento`, `:REALIZA`, `:AFETA`). All code snippets and queries below preserve these exact identifiers so they run out-of-the-box against the database.

---

## Table of Contents

1. [Conceptual Foundation and Model Architecture](#1-conceptual-foundation-and-model-architecture)
2. [Data Dictionary (Nodes, Relationships, and Indexes)](#2-data-dictionary-nodes-relationships-and-indexes)
3. [Sample Dataset Analysis](#3-sample-dataset-analysis)
4. [Analytical Considerations and Future Evolutions](#4-analytical-considerations-and-future-evolutions)
5. [How to Run and Populate the Database with New Data](#5-how-to-run-and-populate-the-database-with-new-data)
6. [Useful Cypher Queries for Ethological Analysis](#6-useful-cypher-queries-for-ethological-analysis)
7. [References](#7-references)

---

## 1. Conceptual Foundation and Model Architecture

In primate behavioral studies — as well as in **Computer Vision** pipelines that detect interactions from video streams — a behavioral episode rarely reduces to a static binary link between two animals. A single event may involve multiple individuals taking on distinct roles (such as an alpha male emitting an alarm call that simultaneously alerts the entire family), occur at specific geographic coordinates, span a defined start time and duration, involve physical habitat elements, and undergo subsequent expert review.

To capture this richness with high fidelity on a *Labeled Property Graph* (LPG), the database adopts an **Event-Centric Graph Pattern (Event Reification)**:

- Instead of modeling behaviors merely as direct edges between two monkeys — e.g., `(monkeyA)-[:GROOMS]->(monkeyB)` — each behavioral occurrence is modeled as a **first-class central node (`:Comportamento`)**.
- This enables **n-ary relationships** (collective or directed actions), native **spatiotemporal attributes** (`inicio`, `duracao`, `localizacao`), links to **ecological substrates and food sources (`:Objeto`)**, and clean separation between raw event detection and **scientific curation (`:Anotacao`)**.

### Schema Diagram (Metamodel)

```mermaid
flowchart LR
    M1["Macaco (Actor)"] -- "REALIZA {papel}" --> C["Comportamento (Event)"]
    C -- "AFETA {efeito}" --> M2["Macaco (Recipient)"]
    C -- "ENVOLVE" --> O["Objeto (Resource / Habitat)"]
    C -- "TEM_ANOTACAO" --> A["Anotacao (Scientific Validation)"]
```

### Core Modeling Pillars

1. **Agency, Directionality, and Collectivity**: Pairing the directed edges `[:REALIZA]` (*performs*) and `[:AFETA]` (*affects*) distinguishes **asymmetric interactions** (allogrooming, alarm calls, parental containment, leading group movement — clearly separating actor from recipient) from **symmetric/collective activities** (feeding together, exploring territory, mutual play, sleeping), where multiple individuals connect to the same event via `[:REALIZA]`.
2. **Native Georeferencing**: Both behavioral events (`:Comportamento`) and habitat resources (`:Objeto`) use Neo4j's native WGS-84 spatial type `point({latitude, longitude})` backed by dedicated spatial point indexes, enabling home-range, displacement, and resource-proximity queries.
3. **Native Temporal Traceability (Zero External Plugins)**: Event timestamps use Cypher's native ISO 8601 `datetime` type (in UTC) paired with an integer `duracao` in minutes. This eliminates external plugin dependencies (such as APOC), keeps timestamps human-readable when inspecting nodes visually, and supports both native temporal arithmetic (`c.inicio + duration({minutes: c.duracao})`, `c.inicio.hour`) and direct epoch extraction (`c.inicio.epochMillis`) for backends written in Python, JavaScript, Java, or C#.
4. **Scientific Auditing and Provenance Layer**: The `:Anotacao` node decouples event registration from expert validation (`anotador`, `confianca`, `validado`, `observacoes`), supporting hybrid workflows (such as Computer Vision predictions audited by human researchers, or inter-observer reliability checks).

---

## 2. Data Dictionary (Nodes, Relationships, and Indexes)

### 2.1. Node Labels

| Label | Description | Properties | Sample Values |
| :--- | :--- | :--- | :--- |
| **`Macaco`** *(Monkey)* | Individual belonging to the monitored family group. | `id` *(String, Unique)*<br>`nome` *(String — name)*<br>`idade` *(Integer — age in years)*<br>`sexo` *(String: `"M"` \| `"F"`)*<br>`hierarquia` *(String — social rank)*<br>`grupo_social` *(String, Indexed)* | `"PAI001"`, `"Chefe"`, `15`, `"M"`, `"alfa"`, `"G1"` |
| **`Comportamento`** *(Behavior)* | Ethological event recorded at a given time and place. | `id` *(String, Unique)*<br>`tipo` *(String, Indexed — behavior type)*<br>`inicio` *(DateTime ISO 8601, Indexed)*<br>`duracao` *(Integer — minutes)*<br>`localizacao` *(Point WGS-84, Point Index)* | `"C012"`, `"vocalização de alarme"`, `datetime("2023-10-01T14:00:00Z")`, `1`, `point({latitude: 27.1750, longitude: 78.0420})` |
| **`Objeto`** *(Object)* | Physical habitat feature, territorial landmark, or food/water source. | `id` *(String, Unique)*<br>`tipo_objeto` *(String — object type)*<br>`localizacao` *(Point WGS-84, Point Index)* | `"OBJ007"`, `"bananas"`, `point({latitude: 27.1750, longitude: 78.0420})` |
| **`Anotacao`** *(Annotation)* | Researcher validation record, confidence score, and field notes. | `id` *(String, Unique)*<br>`tipo_comportamento` *(String)*<br>`validado` *(Boolean)*<br>`anotador` *(String — researcher ID)*<br>`data_anotacao` *(DateTime ISO 8601)*<br>`confianca` *(Float: `0.0`–`1.0`)*<br>`observacoes` *(String — notes)* | `"ANN012"`, `"vocalização de alarme"`, `true`, `"pesquisador_2"`, `datetime("2023-10-01T20:10:00Z")`, `0.98`, `"Vocalização clara..."` |

### 2.2. Relationship Types (Edges)

| Relationship | Direction | Properties | Model Semantics |
| :--- | :--- | :--- | :--- |
| **`REALIZA`** *(Performs)* | `(:Macaco) -> (:Comportamento)` | `papel` *(String — role)* | Identifies who actively executes or participates in the behavior (`"cuidador"`, `"cuidadora"`, `"explorador"`, `"exploradora"`, `"participante"`, `"jogador"`, `"descansando"`, `"sentinela"`, `"líder"`, `"iniciador"`, `"vigia"`). |
| **`AFETA`** *(Affects)* | `(:Comportamento) -> (:Macaco)` | `efeito` *(String — effect)* | Identifies the individuals targeted or impacted by the event (`"recebendo cuidado"`, `"alertado"`, `"seguimento"`, `"limita distância"`). |
| **`ENVOLVE`** *(Involves)* | `(:Comportamento) -> (:Objeto)` | *(none)* | Links the behavior to the food resource, shelter, or territory used. Optional for purely social or vocal interactions. |
| **`TEM_ANOTACAO`** *(Has Annotation)* | `(:Comportamento) -> (:Anotacao)` | *(none)* | Connects a behavioral episode to a researcher's validation record. |

### 2.3. Integrity Constraints and Indexes

- **Uniqueness (`UNIQUE CONSTRAINTS`)**: Enforced on `id` across `:Macaco`, `:Comportamento`, `:Objeto`, and `:Anotacao`, ensuring referential integrity and idempotent *upsert* behavior via `MERGE ... SET`.
- **Lookup / Range Indexes (`INDEX`)**:
  - `Comportamento(inicio)` — optimizes temporal window filtering (`DateTime`) and chronological sorting.
  - `Comportamento(tipo)` — speeds up aggregations by ethogram category.
  - `Macaco(grupo_social)` — prepares the database to scale across multiple social groups (`G1`, `G2`, etc.).
- **Geospatial Indexes (`POINT INDEX`)**:
  - `Comportamento(localizacao)` and `Objeto(localizacao)` — enable fast radius and distance queries.

---

## 3. Sample Dataset Analysis

The script [`comportamento_modelo.cypher`](./comportamento_modelo.cypher) simulates **24 hours in the ecological and social life** of a 4-member family (`grupo_social: "G1"`) on **October 1, 2023** (**36 nodes** and **71 relationships** in total), using simulated geographic coordinates located in northern India (`27.1750° N – 27.1766° N`, `78.0420° E – 78.0441° E`, a classic habitat region for *Macaca mulatta*).

### 3.1. Family Structure (`grupo_social: "G1"`)

| ID | Name | Sex | Age | Rank (`hierarquia`) | Behavioral Profile in the Dataset |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `PAI001` | **Chefe** | M | 15 yrs | `alfa` *(alpha)* | Initiates morning grooming with his partner, acts as sentinel under threat, leads group displacement, and emits containment calls to protect juveniles. |
| `MAE002` | **Rainha** | F | 12 yrs | `beta` *(beta)* | Receives morning grooming from the alpha male, joins group foraging/exploration, and performs maternal care (post-play grooming on her juvenile son). |
| `FIL003` | **Pipoca** | M | 4 yrs | `subordinado` *(subordinate)* | Juvenile active in social play (initiates chase play), subject to paternal vigilance, and recipient of maternal grooming. |
| `FIL004` | **Luna** | F | 3 yrs | `subordinado` *(subordinate)* | Juvenile play partner of her brother; accompanies the family across meals, movements, and alarm responses. |

### 3.2. Environmental Landmarks and Resources (`8 Objects`)

Habitat objects span two spatial zones roughly **250 meters** apart:

- **Core Base / Sleeping Site (`~27.1750, 78.0420`)**:
  - `OBJ003` (*`árvore com frutas`* — fruit tree), `OBJ005` (*`sombra de árvore`* — tree shade), `OBJ007` (*`bananas`*), and `OBJ008` (*`folhas tenras`* — tender leaves, at `27.1751, 78.0422`).
- **Displacement Zone / Alternative Territory (`~27.1760–27.1766, 78.0430–78.0441`)**:
  - `OBJ002` (*`água`* — water source), `OBJ004` (*`pedra`* — rock), `OBJ006` (*`território alternativo`* — alternative territory), and `OBJ009` (*`insetos no solo`* — ground insects).

### 3.3. Reconstructed Daily Timeline (`16 Behaviors` and `8 Annotations`)

| Time (UTC) | Duration | ID | Type (`tipo`) | Actors (`REALIZA`) | Recipients (`AFETA`) | Object (`ENVOLVE`) | Annotation (`confianca`) |
| :---: | :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **06:30** | 15 min | `C004` | `catação` *(grooming)* | Chefe (*cuidador*) | Rainha (*recebendo cuidado*) | `OBJ003` (fruit tree) | — |
| **07:00** | 45 min | `C005` | `explorar` *(explore)* | Whole group (*explorador/a*) | — | `OBJ003` (fruit tree) | — |
| **08:00** | 20 min | `C001` | `comer` *(eat)* | Whole group (*participante*) | — | `OBJ007` (bananas) | — |
| **08:20** | 30 min | `C006` | `brincar` *(play)* | Pipoca, Luna (*jogador*) | — | `OBJ005` (tree shade) | — |
| **12:30** | 25 min | `C002` | `comer` *(eat)* | Whole group (*participante*) | — | `OBJ008` (tender leaves) | — |
| **13:00** | 30 min | `C010` | `descansar` *(rest)* | Chefe, Rainha (*descansando*) | — | `OBJ003` (fruit tree) | `ANN010` (`0.95`, res. 1) |
| **13:00** | 30 min | `C011` | `brincar` *(play)* | Pipoca, Luna (*jogador*) | — | `OBJ003` (fruit tree) | `ANN011` (`0.92`, res. 1) |
| **14:00** | 1 min | `C012` | `vocalização de alarme` *(alarm call)* | Chefe (*sentinela*) | Rainha, Pipoca, Luna (*alertado*) | — | `ANN012` (`0.98`, res. 2) |
| **14:05** | 5 min | `C013` | `liderar deslocamento` *(lead move)* | Chefe (*líder*) | Rainha, Pipoca, Luna (*seguimento*) | — | `ANN013` (`0.97`, res. 1) |
| **14:10** | 110 min | `C014` | `explorar` *(explore)* | Whole group (*explorador/a*) | — | `OBJ006` (alt. territory) | `ANN014` (`0.93`, res. 2) |
| **15:00** | 20 min | `C017` | `brincadeira de perseguição` *(chase play)* | Pipoca (*iniciador*), Luna (*participante*) | — | — | `ANN017` (`0.91`, res. 1) |
| **15:21** | 1 min | `C018` | `vocalização de contenção` *(containment call)* | Chefe (*vigia*) | Pipoca, Luna (*limita distância*) | — | `ANN018` (`0.96`, res. 2) |
| **15:30** | 15 min | `C019` | `catação` *(grooming)* | Rainha (*cuidadora*) | Pipoca (*recebendo cuidado*) | `OBJ004` (rock) | `ANN019` (`0.99`, res. 1) |
| **17:00** | 5 min | `C015` | `hidratar-se` *(drink water)* | Whole group (*participante*) | — | `OBJ002` (water) | — |
| **17:30** | 30 min | `C003` | `comer` *(eat)* | Whole group (*participante*) | — | `OBJ009` (ground insects) | — |
| **18:30** | 720 min | `C016` | `dormir` *(sleep)* | Whole group (*participante*) | — | `OBJ005` (tree shade) | — |

### 3.4. Key Ethological Patterns Captured by the Sample Data

- **Circadian Dietary Shift**: The group transitions from energy-rich fruit in the morning (`bananas`, `C001`) to folivory at midday (`folhas tenras`, `C002`) and protein-rich insect foraging in the late afternoon (`insetos no solo`, `C003`), reflecting the omnivorous dietary plasticity of rhesus macaques.
- **Age-Partitioned Concurrency (`13:00`)**: Events `C010` and `C011` occur at the exact same time and place (`OBJ003`), capturing adults resting while juveniles engage in social play.
- **Temporal Nesting and Causal Chaining (`14:00–16:00`)**:
  1. A perceived threat triggers `C012` (*alarm call* at 14:00) -> prompts `C013` (*leading group movement* at 14:05) -> transitions into exploring the *alternative territory* in `C014` (`14:10` to `16:00`).
  2. **Nested inside the `C014` exploration window**, the juveniles engage in chase play (`C017`, `15:00–15:20`); one minute after the chase ends (`15:21`), the alpha male emits a *containment call* (`C018`) to prevent them from straying in unfamiliar territory, followed at `15:30` by *maternal grooming* (`C019`), reducing tension and reinforcing affiliative bonds.
- **Partial Annotation Coverage**: Half of the behavioral events (8 out of 16) have `:Anotacao` nodes (logged in the evening between `20:00Z` and `20:35Z` by `pesquisador_1` and `pesquisador_2`), illustrating a realistic curation workflow where routine events await review while key social interactions have already been validated.

---

## 4. Analytical Considerations and Future Evolutions

The core ontology established in the script allows the database to grow primarily through the **continuous population of new nodes and edges** as field observations or Computer Vision detections arrive, without requiring schema migrations. Should the project be expanded in future iterations, three refinements stand out:

1. **Controlled Vocabulary for `papel` (Role)**: Gendered Portuguese inflections currently coexist (e.g., `"explorador"` / `"exploradora"`, `"cuidador"` / `"cuidadora"`). Adopting gender-invariant role tokens simplifies Cypher aggregations without requiring composite `IN [...]` filters, since biological sex is already stored in `Macaco.sexo`.
2. **Explicit Kinship and Dominance Edges Between Individuals**: Wild *Macaca mulatta* troops exhibit rich matrilineal structures and dominance hierarchies (Altmann, 1962; Hill, 1990). Adding optional structural edges between individuals — such as `(:Macaco)-[:PARENTE_DE {grau: ...}]->(:Macaco)` or `(:Macaco)-[:DOMINA]->(:Macaco)` — would allow direct cross-analysis of kinship, grooming rates, and coalitions.
3. **Explicit Event Chaining (`[:DESENCADEIA]`)**: For behavioral sequence analysis (e.g., alarm -> displacement -> exploration, or chase play -> containment call -> grooming), optional `(:Comportamento)-[:DESENCADEIA]->(:Comportamento)` edges can make causal transitions explicit alongside timestamp proximity.

---

## 5. How to Run and Populate the Database with New Data

### 5.1. Prerequisites and Initial Load

Because the script relies exclusively on native Cypher types (`datetime` and `point`), **no external plugins (such as APOC) are required**. It runs out-of-the-box on any **Neo4j 5.x or 2025.x+** instance:

- **In the cloud (fastest for demos)**: spin up a free instance on [Neo4j AuraDB Free](https://neo4j.com/cloud/aura-free/) or [Neo4j Sandbox](https://sandbox.neo4j.com/), open *Query / Neo4j Browser*, paste the contents of [`comportamento_modelo.cypher`](./comportamento_modelo.cypher), and run.
- **Via local Docker**:
  ```bash
  docker run -d \
    --name neo4j-rhesus \
    -p 7474:7474 -p 7687:7687 \
    -e NEO4J_AUTH=neo4j/secure_password \
    neo4j:2025.05.0
  ```
- **Via command line (`cypher-shell`)**:
  ```bash
  cypher-shell -u neo4j -p secure_password -f comportamento_modelo.cypher
  ```
  > The script uses `IF NOT EXISTS` (for constraints and indexes) and `MERGE ... SET` (for nodes and relationships), acting as an **idempotent upsert**: it can be re-executed safely as many times as needed without duplicating records.
  >
  > **Neo4j Browser Tip:** If pasting the entire file into Neo4j Browser, enable **`Enable multi statement query editor`** in *Browser Settings* (`⚙️`) so multiple semicolon-separated statements run in a single execution.

---

### 5.2. Conventions for Adding New Data

When feeding new records into the graph, follow these conventions:

- **Unique Identifiers (`id`)**:
  - `:Macaco` -> semantic or sequential prefixes (e.g., `MAC005`, `FIL005`).
  - `:Objeto` -> `OBJ010`, `OBJ011`, ...
  - `:Comportamento` -> `C020`, `C021`, ...
  - `:Anotacao` -> `ANN020` (or `ANN020_P1` when multiple researchers annotate the same event `C020`).
- **Data Types and Units**:
  - `inicio` and `data_anotacao`: native ISO 8601 `datetime` with explicit timezone (e.g., `datetime("2023-10-02T07:15:00Z")`).
  - `duracao`: integer (`Integer`) in **minutes**.
  - `localizacao`: WGS-84 decimal coordinates via `point({latitude: <lat>, longitude: <lon>})`.
  - `confianca`: floating-point score (`Float`) between `0.0` and `1.0`.

---

### 5.3. Cypher Templates for Single-Record Insertion

#### A. Register a new individual (`:Macaco`)

```cypher
MERGE (m:Macaco {id: "FIL005"})
  SET m.nome = "Caju",
      m.idade = 1,
      m.sexo = "M",
      m.hierarquia = "subordinado",
      m.grupo_social = "G1";
```

#### B. Register a new environmental object or resource (`:Objeto`)

```cypher
MERGE (o:Objeto {id: "OBJ010"})
  SET o.tipo_objeto = "galho alto de observação",
      o.localizacao = point({latitude: 27.1753, longitude: 78.0423});
```

#### C. Record a new behavioral event (`:Comportamento`)

Example recording a directed interaction (the mother carrying the infant dorsally up to the observation branch):

```cypher
// 1. Create or update the behavioral event node
MERGE (c:Comportamento {id: "C020"})
  SET c.tipo = "transporte dorsal",
      c.inicio = datetime("2023-10-02T07:15:00Z"),
      c.duracao = 10,
      c.localizacao = point({latitude: 27.1753, longitude: 78.0423});

// 2. Connect active actors, affected individuals, and involved habitat object
MATCH (mae:Macaco {id: "MAE002"}),
      (filhote:Macaco {id: "FIL005"}),
      (c:Comportamento {id: "C020"}),
      (galho:Objeto {id: "OBJ010"})
MERGE (mae)-[:REALIZA {papel: "cuidadora"}]->(c)
MERGE (c)-[:AFETA {efeito: "transportado"}]->(filhote)
MERGE (c)-[:ENVOLVE]->(galho);
```

#### D. Attach a scientific annotation (`:Anotacao`)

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

### 5.4. Batch Ingestion via CSV (`LOAD CSV`)

To import tabular logs exported from ethogram tools (e.g., *BORIS*) or Computer Vision pipelines, place `eventos.csv` inside Neo4j's `import/` directory:

```csv
comportamento_id,tipo,inicio_iso,duracao_min,lat,lon,ator_id,papel,alvo_id,efeito,objeto_id
C021,catação,2023-10-02T08:00:00Z,12,27.1750,78.0420,MAE002,cuidadora,FIL004,recebendo cuidado,OBJ003
C022,comer,2023-10-02T08:30:00Z,20,27.1750,78.0420,FIL004,participante,,,OBJ007
```

Then execute the idempotent batch-load query (supporting optional `alvo_id` and `objeto_id` columns):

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

## 6. Useful Cypher Queries for Ethological Analysis

### 6.1. Reconstruct the full daily timeline with computed end times (Daily Ethogram)

```cypher
MATCH (m:Macaco)-[r:REALIZA]->(c:Comportamento)
OPTIONAL MATCH (c)-[af:AFETA]->(alvo:Macaco)
OPTIONAL MATCH (c)-[:ENVOLVE]->(obj:Objeto)
RETURN c.inicio AS start_time,
       c.inicio + duration({minutes: c.duracao}) AS end_time,
       c.id AS id,
       c.tipo AS behavior,
       c.duracao AS duration_min,
       collect(DISTINCT m.nome + " (" + r.papel + ")") AS actors,
       collect(DISTINCT alvo.nome + " (" + af.efeito + ")") AS recipients,
       obj.tipo_objeto AS resource
ORDER BY c.inicio ASC;
```

### 6.2. Time / Activity Budget per Individual

```cypher
MATCH (m:Macaco)-[:REALIZA]->(c:Comportamento)
RETURN m.nome AS individual,
       m.hierarquia AS rank,
       c.tipo AS activity,
       count(c) AS occurrences,
       sum(c.duracao) AS total_minutes
ORDER BY m.nome, total_minutes DESC;
```

### 6.3. Directed Social Interaction Network (Actor -> Recipient)

```cypher
MATCH (origem:Macaco)-[r:REALIZA]->(c:Comportamento)-[af:AFETA]->(destino:Macaco)
RETURN origem.nome AS actor,
       c.tipo AS interaction,
       r.papel AS actor_role,
       destino.nome AS recipient,
       af.efeito AS recipient_effect,
       count(c) AS frequency
ORDER BY frequency DESC;
```

### 6.4. Territorial Patterns: Explorers of a site and distinct behaviors at the same resource

```cypher
// Individuals who explored the alternative territory and for how long
MATCH (m:Macaco)-[:REALIZA]->(c:Comportamento {tipo: "explorar"})-[:ENVOLVE]->(o:Objeto {tipo_objeto: "território alternativo"})
RETURN m.nome AS monkey, c.duracao AS duration_min;
```

```cypher
// Individuals who engaged in more than one distinct behavior type at the same object/site
MATCH (m:Macaco)-[:REALIZA]->(c1:Comportamento)-[:ENVOLVE]->(o:Objeto),
      (m)-[:REALIZA]->(c2:Comportamento)-[:ENVOLVE]->(o)
WHERE c1.tipo <> c2.tipo AND elementId(c1) < elementId(c2)
RETURN m.nome AS monkey,
       o.tipo_objeto AS site,
       collect(DISTINCT c1.tipo + " / " + c2.tipo) AS distinct_behavior_pairs;
```

### 6.5. Curation Queue: Behavioral Events Pending Scientific Annotation

```cypher
MATCH (c:Comportamento)
WHERE NOT (c)-[:TEM_ANOTACAO]->(:Anotacao)
RETURN c.id AS id,
       c.inicio AS start_time,
       c.tipo AS behavior,
       c.duracao AS duration_min
ORDER BY c.inicio ASC;
```

### 6.6. Geospatial Analysis: Behaviors within a 100-meter radius of the water source

```cypher
MATCH (agua:Objeto {id: "OBJ002"}), (c:Comportamento)
WITH agua, c, round(point.distance(c.localizacao, agua.localizacao), 1) AS distance_meters
WHERE distance_meters <= 100
RETURN c.id AS id,
       c.tipo AS behavior,
       distance_meters
ORDER BY distance_meters ASC;
```

---

## 7. References

### Ethology and Social Behavior of *Macaca mulatta*

- **ADHIKARI, Ramchandra.** Ethogram and time budgeting of rhesus monkey *Macaca mulatta* (Zimmermann, 1789) in Ramdhuni forest, Nepal. *Journal of Research and Development*, v. 6, n. 1, p. 39–50, May 2023. DOI: https://doi.org/10.3126/jrdn.v6i01.55238.
- **ALTMANN, Stuart A.** A field study of the sociobiology of rhesus monkeys, *Macaca mulatta*. *Annals of the New York Academy of Sciences*, v. 102, p. 338–435, 1962.
- **HILL, David A.** Social relationships between adult male and female rhesus macaques: II. non-sexual affiliative behaviour. *Primates*, v. 31, n. 1, p. 33–50, Jan. 1990. DOI: https://doi.org/10.1007/BF02382930.
- **ROBINSON, Lauren M. et al.** Rhesus macaque personality, dominance, behavior, and health. *American Journal of Primatology*, v. 80, n. 2, e22739, Feb. 2018. DOI: https://doi.org/10.1002/ajp.22739.

### Graph Theory, Graph Databases, and Biological Data Science

- **CHOI, Byron et al.** Data engineering in graph databases. In: GELENBE, E. et al. (Ed.). *Computer and Information Sciences*. Dordrecht: Springer, 2010. (Lecture Notes in Electrical Engineering, v. 62). DOI: https://doi.org/10.1007/978-90-481-9794-1_26.
- **DIESTEL, Reinhard.** *Graph Theory*. 2nd ed. Springer-Verlag, 2000.
- **MAZEIN, I. et al.** Graph databases in systems biology: a systematic review. *Briefings in Bioinformatics*, v. 25, n. 6, 2024.
- **NEO4J.** *Cypher: Neo4j’s declarative query language*. Available at: https://neo4j.com/docs/cypher/.
- **ROBINSON, Ian; WEBBER, Jim; EIFREM, Emil.** *Graph Databases*. 2nd ed. O’Reilly Media, 2015.
- **VICKNAIR, Chad et al.** A comparison of a graph database and a relational database: a data provenance perspective. In: *Proceedings of the 48th Annual Southeast Regional Conference (ACMSE ’10)*. New York: ACM, 2010. DOI: https://doi.org/10.1145/1900008.1900067.
