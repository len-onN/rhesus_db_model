// --- CONSTRAINTS ---
CREATE CONSTRAINT IF NOT EXISTS FOR (m:Macaco) REQUIRE m.id IS UNIQUE;
CREATE CONSTRAINT IF NOT EXISTS FOR (c:Comportamento) REQUIRE c.id IS UNIQUE;
CREATE CONSTRAINT IF NOT EXISTS FOR (o:Objeto) REQUIRE o.id IS UNIQUE;
CREATE CONSTRAINT IF NOT EXISTS FOR (a:Anotacao) REQUIRE a.id IS UNIQUE;

// --- ÍNDICES PARA PERFORMANCE ---
CREATE INDEX IF NOT EXISTS FOR (c:Comportamento) ON (c.inicio);
CREATE INDEX IF NOT EXISTS FOR (c:Comportamento) ON (c.tipo);
CREATE POINT INDEX IF NOT EXISTS FOR (c:Comportamento) ON (c.localizacao);
CREATE POINT INDEX IF NOT EXISTS FOR (o:Objeto) ON (o.localizacao);
CREATE INDEX IF NOT EXISTS FOR (m:Macaco) ON (m.grupo_social);
// --- MACACOS ---
MERGE (pai:Macaco {id: "PAI001"})
  ON CREATE SET pai.nome = "Chefe", pai.idade = 15, pai.sexo = "M", pai.hierarquia = "alfa", pai.grupo_social = "G1";
MERGE (mae:Macaco {id: "MAE002"})
  ON CREATE SET mae.nome = "Rainha", mae.idade = 12, mae.sexo = "F", mae.hierarquia = "beta", mae.grupo_social = "G1";
MERGE (filho:Macaco {id: "FIL003"})
  ON CREATE SET filho.nome = "Pipoca", filho.idade = 4, filho.sexo = "M", filho.hierarquia = "subordinado", filho.grupo_social = "G1";
MERGE (filha:Macaco {id: "FIL004"})
  ON CREATE SET filha.nome = "Luna", filha.idade = 3, filha.sexo = "F", filha.hierarquia = "subordinado", filha.grupo_social = "G1";

// --- OBJETOS DO AMBIENTE ---
MERGE (agua:Objeto {id: "OBJ002"})
  ON CREATE SET agua.tipo_objeto = "água", agua.localizacao = point({latitude: 27.1760, longitude: 78.0430});
MERGE (arvore:Objeto {id: "OBJ003"})
  ON CREATE SET arvore.tipo_objeto = "árvore com frutas", arvore.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MERGE (pedra:Objeto {id: "OBJ004"})
  ON CREATE SET pedra.tipo_objeto = "pedra", pedra.localizacao = point({latitude: 27.1762, longitude: 78.0435});
MERGE (sombra:Objeto {id: "OBJ005"})
  ON CREATE SET sombra.tipo_objeto = "sombra de árvore", sombra.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MERGE (territorio2:Objeto {id: "OBJ006"})
  ON CREATE SET territorio2.tipo_objeto = "território alternativo", territorio2.localizacao = point({latitude: 27.1765, longitude: 78.0440});

// --- FONTES DE ALIMENTO ESPECÍFICAS ---
MERGE (bananas:Objeto {id: "OBJ007"})
  ON CREATE SET bananas.tipo_objeto = "bananas", bananas.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MERGE (folhas:Objeto {id: "OBJ008"})
  ON CREATE SET folhas.tipo_objeto = "folhas tenras", folhas.localizacao = point({latitude: 27.1751, longitude: 78.0422});
MERGE (insetos:Objeto {id: "OBJ009"})
  ON CREATE SET insetos.tipo_objeto = "insetos no solo", insetos.localizacao = point({latitude: 27.1766, longitude: 78.0441});

// --- AJUSTE TEMPORAL REALISTA DAS ATIVIDADES DO GRUPO ---

// 0. Despertar e catação mútua do casal alfa às 06:30
MERGE (c004:Comportamento {id: "C004"})
  ON CREATE SET c004.tipo = "catação", c004.inicio = apoc.date.parse("2023-10-01T06:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c004.duracao = 15, c004.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (c004:Comportamento {id: "C004"}), (arvore:Objeto {id: "OBJ003"})
MERGE (pai)-[:REALIZA {papel: "cuidador"}]->(c004)
MERGE (c004)-[:AFETA {efeito: "recebendo cuidado"}]->(mae)
MERGE (c004)-[:ENVOLVE]->(arvore);

// 1. Exploração matinal do grupo às 07:00
MERGE (c005:Comportamento {id: "C005"})
  ON CREATE SET c005.tipo = "explorar", c005.inicio = apoc.date.parse("2023-10-01T07:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c005.duracao = 45, c005.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c005:Comportamento {id: "C005"}), (arvore:Objeto {id: "OBJ003"})
MERGE (pai)-[:REALIZA {papel: "explorador"}]->(c005)
MERGE (mae)-[:REALIZA {papel: "exploradora"}]->(c005)
MERGE (filho)-[:REALIZA {papel: "explorador"}]->(c005)
MERGE (filha)-[:REALIZA {papel: "exploradora"}]->(c005)
MERGE (c005)-[:ENVOLVE]->(arvore);

// 2. Desjejum do grupo às 08:00 (Bananas)
MERGE (c001:Comportamento {id: "C001"})
  ON CREATE SET c001.tipo = "comer", c001.inicio = apoc.date.parse("2023-10-01T08:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c001.duracao = 20, c001.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c001:Comportamento {id: "C001"}), (bananas:Objeto {id: "OBJ007"})
MERGE (pai)-[:REALIZA {papel: "participante"}]->(c001)
MERGE (mae)-[:REALIZA {papel: "participante"}]->(c001)
MERGE (filho)-[:REALIZA {papel: "participante"}]->(c001)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c001)
MERGE (c001)-[:ENVOLVE]->(bananas);

// 3. Brincadeira pós-desjejum dos filhotes às 08:20
MERGE (c006:Comportamento {id: "C006"})
  ON CREATE SET c006.tipo = "brincar", c006.inicio = apoc.date.parse("2023-10-01T08:20:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c006.duracao = 30, c006.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c006:Comportamento {id: "C006"}), (sombra:Objeto {id: "OBJ005"})
MERGE (filho)-[:REALIZA {papel: "jogador"}]->(c006)
MERGE (filha)-[:REALIZA {papel: "jogador"}]->(c006)
MERGE (c006)-[:ENVOLVE]->(sombra);

// 4. Almoço do grupo às 12:30 (Folhas)
MERGE (c002:Comportamento {id: "C002"})
  ON CREATE SET c002.tipo = "comer", c002.inicio = apoc.date.parse("2023-10-01T12:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c002.duracao = 25, c002.localizacao = point({latitude: 27.1751, longitude: 78.0422});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c002:Comportamento {id: "C002"}), (folhas:Objeto {id: "OBJ008"})
MERGE (pai)-[:REALIZA {papel: "participante"}]->(c002)
MERGE (mae)-[:REALIZA {papel: "participante"}]->(c002)
MERGE (filho)-[:REALIZA {papel: "participante"}]->(c002)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c002)
MERGE (c002)-[:ENVOLVE]->(folhas);

// 5. Crianças brincam enquanto adultos descansam após exploração matinal
MERGE (c010:Comportamento {id: "C010"})
  ON CREATE SET c010.tipo = "descansar", c010.inicio = apoc.date.parse("2023-10-01T13:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c010.duracao = 30, c010.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (c010:Comportamento {id: "C010"}), (arvore:Objeto {id: "OBJ003"})
MERGE (pai)-[:REALIZA {papel: "descansando"}]->(c010)
MERGE (mae)-[:REALIZA {papel: "descansando"}]->(c010)
MERGE (c010)-[:ENVOLVE]->(arvore);

// --- ANOTAÇÃO PARA C010 ---
MERGE (ann010:Anotacao {id: "ANN010"})
  ON CREATE SET ann010.tipo_comportamento = "descansar",
      ann010.validado = true,
      ann010.anotador = "pesquisador_1",
      ann010.data_anotacao = apoc.date.parse("2023-10-01T20:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann010.confianca = 0.95,
      ann010.observacoes = "Comportamento típico pós-exploração matinal";
MATCH (c:Comportamento {id: "C010"}), (a:Anotacao {id: "ANN010"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

MERGE (c011:Comportamento {id: "C011"})
  ON CREATE SET c011.tipo = "brincar", c011.inicio = apoc.date.parse("2023-10-01T13:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c011.duracao = 30, c011.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c011:Comportamento {id: "C011"}), (arvore:Objeto {id: "OBJ003"})
MERGE (filho)-[:REALIZA {papel: "jogador"}]->(c011)
MERGE (filha)-[:REALIZA {papel: "jogador"}]->(c011)
MERGE (c011)-[:ENVOLVE]->(arvore);

// --- ANOTAÇÃO PARA C011 ---
MERGE (ann011:Anotacao {id: "ANN011"})
  ON CREATE SET ann011.tipo_comportamento = "brincar",
      ann011.validado = true,
      ann011.anotador = "pesquisador_1",
      ann011.data_anotacao = apoc.date.parse("2023-10-01T20:05:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann011.confianca = 0.92,
      ann011.observacoes = "Brincadeira social entre irmãos, importante para desenvolvimento";
MATCH (c:Comportamento {id: "C011"}), (a:Anotacao {id: "ANN011"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 6. Ameaça percebida às 14:00
MERGE (c012:Comportamento {id: "C012"})
  ON CREATE SET c012.tipo = "vocalização de alarme", c012.inicio = apoc.date.parse("2023-10-01T14:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c012.duracao = 1, c012.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c012:Comportamento {id: "C012"})
MERGE (pai)-[:REALIZA {papel: "sentinela"}]->(c012)
MERGE (c012)-[:AFETA {efeito: "alertado"}]->(mae)
MERGE (c012)-[:AFETA {efeito: "alertado"}]->(filho)
MERGE (c012)-[:AFETA {efeito: "alertado"}]->(filha);

// --- ANOTAÇÃO PARA C012 ---
MERGE (ann012:Anotacao {id: "ANN012"})
  ON CREATE SET ann012.tipo_comportamento = "vocalização de alarme",
      ann012.validado = true,
      ann012.anotador = "pesquisador_2",
      ann012.data_anotacao = apoc.date.parse("2023-10-01T20:10:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann012.confianca = 0.98,
      ann012.observacoes = "Vocalização clara de alarme, toda família respondeu imediatamente";
MATCH (c:Comportamento {id: "C012"}), (a:Anotacao {id: "ANN012"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 7. Coordenação de deslocamento às 14:05
MERGE (c013:Comportamento {id: "C013"})
  ON CREATE SET c013.tipo = "liderar deslocamento", c013.inicio = apoc.date.parse("2023-10-01T14:05:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c013.duracao = 5, c013.localizacao = point({latitude: 27.1755, longitude: 78.0425});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c013:Comportamento {id: "C013"})
MERGE (pai)-[:REALIZA {papel: "líder"}]->(c013)
MERGE (c013)-[:AFETA {efeito: "seguimento"}]->(mae)
MERGE (c013)-[:AFETA {efeito: "seguimento"}]->(filho)
MERGE (c013)-[:AFETA {efeito: "seguimento"}]->(filha);

// --- ANOTAÇÃO PARA C013 ---
MERGE (ann013:Anotacao {id: "ANN013"})
  ON CREATE SET ann013.tipo_comportamento = "liderar deslocamento",
      ann013.validado = true,
      ann013.anotador = "pesquisador_1",
      ann013.data_anotacao = apoc.date.parse("2023-10-01T20:15:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann013.confianca = 0.97,
      ann013.observacoes = "Liderança clara do macho alfa após alerta";
MATCH (c:Comportamento {id: "C013"}), (a:Anotacao {id: "ANN013"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 8. Exploração longa do novo território das 14:10 às 16:00
MERGE (c014:Comportamento {id: "C014"})
  ON CREATE SET c014.tipo = "explorar", c014.inicio = apoc.date.parse("2023-10-01T14:10:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c014.duracao = 110, c014.localizacao = point({latitude: 27.1765, longitude: 78.0440});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c014:Comportamento {id: "C014"}), (territorio2:Objeto {id: "OBJ006"})
MERGE (pai)-[:REALIZA {papel: "explorador"}]->(c014)
MERGE (mae)-[:REALIZA {papel: "exploradora"}]->(c014)
MERGE (filho)-[:REALIZA {papel: "explorador"}]->(c014)
MERGE (filha)-[:REALIZA {papel: "exploradora"}]->(c014)
MERGE (c014)-[:ENVOLVE]->(territorio2);

// --- ANOTAÇÃO PARA C014 ---
MERGE (ann014:Anotacao {id: "ANN014"})
  ON CREATE SET ann014.tipo_comportamento = "explorar",
      ann014.validado = true,
      ann014.anotador = "pesquisador_2",
      ann014.data_anotacao = apoc.date.parse("2023-10-01T20:20:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann014.confianca = 0.93,
      ann014.observacoes = "Exploração coordenada em grupo, comportamento de segurança";
MATCH (c:Comportamento {id: "C014"}), (a:Anotacao {id: "ANN014"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 9. Brincadeira entre irmãos durante a exploração
MERGE (c017:Comportamento {id: "C017"})
  ON CREATE SET c017.tipo = "brincadeira de perseguição", c017.inicio = apoc.date.parse("2023-10-01T15:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c017.duracao = 20, c017.localizacao = point({latitude: 27.1762, longitude: 78.0435});
MATCH (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c017:Comportamento {id: "C017"})
MERGE (filho)-[:REALIZA {papel: "iniciador"}]->(c017)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c017);

// --- ANOTAÇÃO PARA C017 ---
MERGE (ann017:Anotacao {id: "ANN017"})
  ON CREATE SET ann017.tipo_comportamento = "brincadeira de perseguição",
      ann017.validado = true,
      ann017.anotador = "pesquisador_1",
      ann017.data_anotacao = apoc.date.parse("2023-10-01T20:25:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann017.confianca = 0.91,
      ann017.observacoes = "Comportamento lúdico típico entre jovens, importante para vínculos sociais";
MATCH (c:Comportamento {id: "C017"}), (a:Anotacao {id: "ANN017"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 10. Vocalização de contenção do pai para os filhos não se afastarem
MERGE (c018:Comportamento {id: "C018"})
  ON CREATE SET c018.tipo = "vocalização de contenção", c018.inicio = apoc.date.parse("2023-10-01T15:21:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c018.duracao = 1, c018.localizacao = point({latitude: 27.1763, longitude: 78.0436});
MATCH (pai:Macaco {id: "PAI001"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c018:Comportamento {id: "C018"})
MERGE (pai)-[:REALIZA {papel: "vigia"}]->(c018)
MERGE (c018)-[:AFETA {efeito: "limita distância"}]->(filho)
MERGE (c018)-[:AFETA {efeito: "limita distância"}]->(filha);

// --- ANOTAÇÃO PARA C018 ---
MERGE (ann018:Anotacao {id: "ANN018"})
  ON CREATE SET ann018.tipo_comportamento = "vocalização de contenção",
      ann018.validado = true,
      ann018.anotador = "pesquisador_2",
      ann018.data_anotacao = apoc.date.parse("2023-10-01T20:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann018.confianca = 0.96,
      ann018.observacoes = "Comportamento protetor típico do macho alfa";
MATCH (c:Comportamento {id: "C018"}), (a:Anotacao {id: "ANN018"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 11. Mãe realiza catação (limpeza de piolhos) no filho após a brincadeira
MERGE (c019:Comportamento {id: "C019"})
  ON CREATE SET c019.tipo = "catação", c019.inicio = apoc.date.parse("2023-10-01T15:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c019.duracao = 15, c019.localizacao = point({latitude: 27.1762, longitude: 78.0435});
MATCH (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (c019:Comportamento {id: "C019"}), (pedra:Objeto {id: "OBJ004"})
MERGE (mae)-[:REALIZA {papel: "cuidadora"}]->(c019)
MERGE (c019)-[:AFETA {efeito: "recebendo cuidado"}]->(filho)
MERGE (c019)-[:ENVOLVE]->(pedra);

// --- ANOTAÇÃO PARA C019 ---
MERGE (ann019:Anotacao {id: "ANN019"})
  ON CREATE SET ann019.tipo_comportamento = "catação",
      ann019.validado = true,
      ann019.anotador = "pesquisador_1",
      ann019.data_anotacao = apoc.date.parse("2023-10-01T20:35:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"),
      ann019.confianca = 0.99,
      ann019.observacoes = "Comportamento maternal de cuidado, fortalece vínculo mãe-filho";
MATCH (c:Comportamento {id: "C019"}), (a:Anotacao {id: "ANN019"})
MERGE (c)-[:TEM_ANOTACAO]->(a);

// 12. Hidratação e repouso final às 17:00
MERGE (c015:Comportamento {id: "C015"})
  ON CREATE SET c015.tipo = "hidratar-se", c015.inicio = apoc.date.parse("2023-10-01T17:00:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c015.duracao = 5, c015.localizacao = point({latitude: 27.1760, longitude: 78.0430});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c015:Comportamento {id: "C015"}), (agua:Objeto {id: "OBJ002"})
MERGE (pai)-[:REALIZA {papel: "participante"}]->(c015)
MERGE (mae)-[:REALIZA {papel: "participante"}]->(c015)
MERGE (filho)-[:REALIZA {papel: "participante"}]->(c015)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c015)
MERGE (c015)-[:ENVOLVE]->(agua);

// 13. Jantar do grupo às 17:30 (Insetos)
MERGE (c003:Comportamento {id: "C003"})
  ON CREATE SET c003.tipo = "comer", c003.inicio = apoc.date.parse("2023-10-01T17:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c003.duracao = 30, c003.localizacao = point({latitude: 27.1766, longitude: 78.0441});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c003:Comportamento {id: "C003"}), (insetos:Objeto {id: "OBJ009"})
MERGE (pai)-[:REALIZA {papel: "participante"}]->(c003)
MERGE (mae)-[:REALIZA {papel: "participante"}]->(c003)
MERGE (filho)-[:REALIZA {papel: "participante"}]->(c003)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c003)
MERGE (c003)-[:ENVOLVE]->(insetos);

// 14. Grupo dorme às 18:30
MERGE (c016:Comportamento {id: "C016"})
  ON CREATE SET c016.tipo = "dormir", c016.inicio = apoc.date.parse("2023-10-01T18:30:00", "ms", "yyyy-MM-dd'T'HH:mm:ss"), c016.duracao = 720, c016.localizacao = point({latitude: 27.1750, longitude: 78.0420});
MATCH (pai:Macaco {id: "PAI001"}), (mae:Macaco {id: "MAE002"}), (filho:Macaco {id: "FIL003"}), (filha:Macaco {id: "FIL004"}), (c016:Comportamento {id: "C016"}), (sombra:Objeto {id: "OBJ005"})
MERGE (pai)-[:REALIZA {papel: "participante"}]->(c016)
MERGE (mae)-[:REALIZA {papel: "participante"}]->(c016)
MERGE (filho)-[:REALIZA {papel: "participante"}]->(c016)
MERGE (filha)-[:REALIZA {papel: "participante"}]->(c016)
MERGE (c016)-[:ENVOLVE]->(sombra);
