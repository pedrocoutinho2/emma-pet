# Modelos base de contrato EmmaPet (revisão)

Gerado de `sql/006` e `sql/008`. Campos marcados como **loja** vêm da venda; **cliente** o tutor preenche no link.

## Contrato de Creche Pet (`creche`)

```
CONTRATO DE CRECHE PET (DAYCARE)

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata do serviço de creche (daycare) para o pet identificado abaixo, com permanência diurna, recreação supervisionada em grupo, descanso, água à vontade e cuidados básicos, nos dias e horários contratados.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}
Alimentação durante o dia: {{pet_alimentacao}}

3. PLANO CONTRATADO
Plano: {{plano}}
Dias da semana: {{dias_semana}}
Horário: das {{horario_entrada}} às {{horario_saida}}
Início: {{data_inicio}}
Condições do plano: {{condicoes_plano}}

4. VALORES E PAGAMENTO
Valor: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. ADAPTAÇÃO E CONVIVÊNCIA EM GRUPO
O pet passa por um período de adaptação, e a CONTRATADA avalia se ele se sente bem e convive com segurança com outros animais. A creche envolve brincadeiras em grupo, e pequenos arranhões ou marcas leves de brincadeira podem acontecer mesmo com supervisão. Se o pet mostrar agressividade, estresse intenso ou comportamento que coloque em risco ele mesmo, outros animais ou a equipe, a CONTRATADA poderá suspender a frequência e conversar com o CONTRATANTE sobre a melhor solução.

6. SAÚDE PARA FREQUENTAR
O pet só frequenta a creche com vacinas, antipulgas e vermífugo em dia. Não podem frequentar enquanto durar a condição: fêmeas no cio, pets com doença contagiosa, febre, diarreia, vômito, tosse, feridas abertas ou parasitas. Nesses casos a CONTRATADA pode recusar a entrada ou pedir a retirada antecipada do pet.

7. OBRIGAÇÕES DA CONTRATADA
• Manter ambiente limpo, seguro e com supervisão durante todo o período
• Oferecer água fresca e locais de descanso
• Administrar as medicações informadas, nas doses e horários indicados
• Avisar o CONTRATANTE sobre qualquer alteração de saúde ou comportamento

8. OBRIGAÇÕES DO CONTRATANTE
• Prestar informações verdadeiras sobre a saúde e o comportamento do pet
• Manter vacinas, antipulgas e vermífugo em dia e apresentar a carteira de vacinação quando solicitado
• Entregar e buscar o pet nos horários combinados
• Fornecer alimentação e medicações, quando necessário, com as orientações por escrito
• Manter o telefone e o contato de emergência disponíveis

9. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

10. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Doenças pré-existentes ou condições de saúde não informadas pelo CONTRATANTE
• Pequenas lesões próprias da convivência e da brincadeira em grupo
• Intercorrências decorrentes de idade avançada, causas naturais ou condições não informadas
• Objetos deixados com o pet, como coleiras, brinquedos e roupas

11. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

12. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

13. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

14. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}
```

Campos:

- Nome completo: cliente (obrigatório)
- CPF: loja (obrigatório)
- Endereço completo: cliente (obrigatório)
- Telefone (WhatsApp): cliente (obrigatório)
- E-mail: cliente
- Contato de emergência (nome e telefone): cliente (obrigatório)
- Nome do pet: cliente (obrigatório)
- Espécie e raça: cliente (obrigatório)
- Idade: cliente (obrigatório)
- Peso (kg): cliente
- Sexo: cliente (obrigatório)
- Castrado?: cliente (obrigatório)
- Vacinas em dia?: cliente (obrigatório)
- Antipulgas e vermífugo em dia?: cliente (obrigatório)
- Tem alguma doença ou condição de saúde? Qual?: cliente (obrigatório)
- Toma alguma medicação? Qual, dose e horários: cliente (obrigatório)
- Come durante o dia? O quê e quanto: cliente
- Comportamento e cuidados especiais: cliente
- Veterinário de confiança (nome e telefone): cliente
- Autoriza fotos e vídeos do pet nas redes sociais da loja?: cliente (obrigatório)
- Plano: loja (obrigatório)
- Dias da semana: loja (obrigatório)
- Horário de entrada: loja (obrigatório)
- Horário de saída: loja (obrigatório)
- Data de início: loja (obrigatório)
- Condições do plano: loja
- Valor total: loja (obrigatório)
- Forma de pagamento: loja (obrigatório)

## Contrato de Banho e Tosa (`estetica`)

```
CONTRATO DE BANHO E TOSA

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata dos serviços de estética (banho, tosa e cuidados relacionados) descritos abaixo, para o pet identificado neste contrato.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}
Sensibilidades (ouvido, patas, secador, barulho): {{pet_sensibilidades}}

3. SERVIÇOS CONTRATADOS
Serviços: {{servicos}}
Data: {{data_servico}} às {{hora_servico}}
Leva e traz: {{leva_traz}}

4. VALORES E PAGAMENTO
Valor total: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. CONDIÇÕES DO SERVIÇO
• Pelagem com nós ou embolada pode exigir desembolo ou tosa mais curta para não machucar o pet. A CONTRATADA avisa o CONTRATANTE antes, e o serviço extra pode ter valor adicional.
• Se forem encontradas pulgas ou carrapatos, a CONTRATADA avisa o CONTRATANTE e pode indicar banho específico, com valor adicional combinado na hora.
• Pets idosos, cardíacos, braquicefálicos (focinho curto) ou muito ansiosos podem ter o atendimento adaptado ou interrompido se houver sinal de estresse ou mal-estar.
• Vermelhidão leve, sensibilidade na pele ou pequenos cortes na tosa de áreas delicadas podem acontecer mesmo com todo o cuidado, e a CONTRATADA avisa o CONTRATANTE se isso ocorrer.

6. OBRIGAÇÕES DA CONTRATADA
• Usar produtos próprios para pets e equipamentos limpos
• Respeitar o bem-estar do pet durante todo o atendimento
• Avisar o CONTRATANTE sobre qualquer alteração de pele, ouvido, unhas ou comportamento percebida no atendimento

7. OBRIGAÇÕES DO CONTRATANTE
• Informar alergias, doenças de pele, sensibilidades e cirurgias recentes
• Manter vacinas, antipulgas e vermífugo em dia
• Entregar e buscar o pet nos horários combinados

8. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

9. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Doenças pré-existentes, alergias ou condições de pele não informadas
• Reações a produtos fornecidos pelo CONTRATANTE
• Intercorrências decorrentes de idade avançada ou condições não informadas
• Objetos deixados com o pet

10. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

11. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

12. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

13. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}
```

Campos:

- Nome completo: cliente (obrigatório)
- CPF: loja (obrigatório)
- Endereço completo: cliente (obrigatório)
- Telefone (WhatsApp): cliente (obrigatório)
- E-mail: cliente
- Contato de emergência (nome e telefone): cliente (obrigatório)
- Nome do pet: cliente (obrigatório)
- Espécie e raça: cliente (obrigatório)
- Idade: cliente (obrigatório)
- Peso (kg): cliente
- Sexo: cliente (obrigatório)
- Castrado?: cliente (obrigatório)
- Vacinas em dia?: cliente (obrigatório)
- Antipulgas e vermífugo em dia?: cliente (obrigatório)
- Tem alguma doença ou condição de saúde? Qual?: cliente (obrigatório)
- Toma alguma medicação? Qual, dose e horários: cliente (obrigatório)
- Sensibilidades (ouvido, patas, secador, barulho): cliente
- Comportamento e cuidados especiais: cliente
- Veterinário de confiança (nome e telefone): cliente
- Autoriza fotos e vídeos do pet nas redes sociais da loja?: cliente (obrigatório)
- Serviços contratados: loja (obrigatório)
- Data: loja (obrigatório)
- Horário: loja (obrigatório)
- Leva e traz: loja (obrigatório)
- Valor total: loja (obrigatório)
- Forma de pagamento: loja (obrigatório)

## Contrato de Adestramento (`adestramento`)

```
CONTRATO DE ADESTRAMENTO

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata do serviço de adestramento do pet identificado abaixo, com o objetivo, a quantidade de aulas e o local descritos neste contrato.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}
Histórico de mordidas ou agressividade: {{pet_historico_agressao}}

3. PROGRAMA CONTRATADO
Objetivo do treino: {{objetivo}}
Local: {{local}}
Endereço das aulas (se a domicílio): {{endereco_aulas}}
Quantidade de aulas: {{qtd_aulas}}
Duração de cada aula: {{duracao_aula}}
Início: {{data_inicio}}

4. VALORES E PAGAMENTO
Valor total: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. RESULTADOS E PARTICIPAÇÃO DO TUTOR
O adestramento usa métodos que respeitam o bem-estar do pet. O resultado depende da constância, do temperamento do pet e da prática das orientações pelo CONTRATANTE e pela família entre as aulas. Por isso a CONTRATADA não garante um resultado específico nem um prazo fixo para alcançá-lo.

6. AULAS E REMARCAÇÕES
Aulas desmarcadas pelo CONTRATANTE com pouca antecedência ou faltas sem aviso podem ser consideradas realizadas, conforme combinado no fechamento da venda. Aulas desmarcadas pela CONTRATADA são sempre repostas.

7. OBRIGAÇÕES DA CONTRATADA
• Avaliar o pet e explicar o plano de treino
• Realizar as aulas contratadas com segurança
• Passar orientações claras para o CONTRATANTE praticar em casa

8. OBRIGAÇÕES DO CONTRATANTE
• Informar com sinceridade todo histórico de mordidas, agressividade ou medo
• Praticar as orientações entre as aulas
• Fornecer guia, coleira ou peitoral adequados e petiscos, quando pedido
• Manter vacinas, antipulgas e vermífugo em dia

9. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

10. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Comportamentos do pet fora das aulas
• Danos causados pelo pet a pessoas, animais ou objetos quando estiver sob a guarda do CONTRATANTE
• Consequências de histórico de agressividade não informado
• Doenças pré-existentes ou condições não informadas

11. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

12. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

13. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

14. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}
```

Campos:

- Nome completo: cliente (obrigatório)
- CPF: loja (obrigatório)
- Endereço completo: cliente (obrigatório)
- Telefone (WhatsApp): cliente (obrigatório)
- E-mail: cliente
- Contato de emergência (nome e telefone): cliente (obrigatório)
- Nome do pet: cliente (obrigatório)
- Espécie e raça: cliente (obrigatório)
- Idade: cliente (obrigatório)
- Peso (kg): cliente
- Sexo: cliente (obrigatório)
- Castrado?: cliente (obrigatório)
- Vacinas em dia?: cliente (obrigatório)
- Antipulgas e vermífugo em dia?: cliente (obrigatório)
- Tem alguma doença ou condição de saúde? Qual?: cliente (obrigatório)
- Toma alguma medicação? Qual, dose e horários: cliente (obrigatório)
- Já mordeu ou mostrou agressividade? Conte como foi: cliente (obrigatório)
- Comportamento e cuidados especiais: cliente
- Veterinário de confiança (nome e telefone): cliente
- Autoriza fotos e vídeos do pet nas redes sociais da loja?: cliente (obrigatório)
- Objetivo do treino: loja (obrigatório)
- Local: loja (obrigatório)
- Endereço das aulas: loja
- Quantidade de aulas: loja (obrigatório)
- Duração de cada aula: loja (obrigatório)
- Data de início: loja (obrigatório)
- Valor total: loja (obrigatório)
- Forma de pagamento: loja (obrigatório)

## Contrato de Transporte Pet (Táxi Dog) (`transporte`)

```
CONTRATO DE TRANSPORTE PET (TÁXI DOG)

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata do transporte do pet identificado abaixo, entre os endereços, na data e no horário descritos neste contrato.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}
Costuma enjoar no carro: {{pet_enjoo}}

3. TRAJETO
Data: {{data_servico}}
Horário de busca: {{hora_busca}}
Endereço de busca: {{endereco_busca}}
Endereço de entrega: {{endereco_entrega}}
Quem entrega o pet: {{quem_entrega}}
Quem recebe o pet: {{quem_recebe}}

4. VALORES E PAGAMENTO
Valor total: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. CONDIÇÕES DO TRANSPORTE
• O pet é transportado em caixa de transporte ou com cinto de segurança próprio para pets, nunca solto no veículo.
• O pet só é entregue à pessoa indicada neste contrato ou a outra pessoa autorizada pelo CONTRATANTE por mensagem.
• Trânsito, chuva forte e outras situações fora do controle da CONTRATADA podem causar atrasos, e o CONTRATANTE será avisado.
• Se não houver ninguém para receber o pet, a CONTRATADA tenta contato e pode levar o pet de volta à loja, com possível cobrança de novo trajeto.

6. OBRIGAÇÕES DA CONTRATADA
• Usar veículo limpo, ventilado e seguro
• Cumprir o trajeto com cuidado e avisar sobre atrasos
• Entregar o pet somente à pessoa autorizada

7. OBRIGAÇÕES DO CONTRATANTE
• Deixar o pet pronto no horário, com guia ou coleira
• Informar se o pet enjoa, tem medo de carro ou alguma condição de saúde
• Garantir que alguém autorizado receba o pet no destino

8. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

9. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Enjoo, vômito ou estresse próprios do deslocamento
• Atrasos causados por trânsito, clima ou fatos fora do seu controle
• Doenças pré-existentes ou condições não informadas
• Objetos deixados com o pet

10. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

11. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

12. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

13. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}
```

Campos:

- Nome completo: cliente (obrigatório)
- CPF: loja (obrigatório)
- Endereço completo: cliente (obrigatório)
- Telefone (WhatsApp): cliente (obrigatório)
- E-mail: cliente
- Contato de emergência (nome e telefone): cliente (obrigatório)
- Nome do pet: cliente (obrigatório)
- Espécie e raça: cliente (obrigatório)
- Idade: cliente (obrigatório)
- Peso (kg): cliente
- Sexo: cliente (obrigatório)
- Castrado?: cliente (obrigatório)
- Vacinas em dia?: cliente (obrigatório)
- Antipulgas e vermífugo em dia?: cliente (obrigatório)
- Tem alguma doença ou condição de saúde? Qual?: cliente (obrigatório)
- Toma alguma medicação? Qual, dose e horários: cliente (obrigatório)
- Costuma enjoar ou ter medo de carro?: cliente (obrigatório)
- Comportamento e cuidados especiais: cliente
- Veterinário de confiança (nome e telefone): cliente
- Autoriza fotos e vídeos do pet nas redes sociais da loja?: cliente (obrigatório)
- Data: loja (obrigatório)
- Horário de busca: loja (obrigatório)
- Endereço de busca: loja (obrigatório)
- Endereço de entrega: loja (obrigatório)
- Quem entrega o pet na busca (nome e telefone): cliente (obrigatório)
- Quem recebe o pet na entrega (nome e telefone): cliente (obrigatório)
- Valor total: loja (obrigatório)
- Forma de pagamento: loja (obrigatório)

## Contrato de Passeio e Pet Sitter (`passeio`)

```
CONTRATO DE PASSEIO E PET SITTER

CONTRATADA
Nome: {{loja.razao_social}}
Nome fantasia: {{loja.nome_fantasia}}
CPF/CNPJ: {{loja.documento}}
Endereço: {{loja.endereco}}
Telefone: {{loja.telefone}}

CONTRATANTE (TUTOR)
Nome: {{tutor_nome}}
CPF: {{tutor_cpf}}
Endereço: {{tutor_endereco}}
Telefone: {{tutor_telefone}}
E-mail: {{tutor_email}}
Contato de emergência: {{contato_emergencia}}

1. OBJETO
Este contrato trata dos serviços de passeio e de visitas na casa do CONTRATANTE (pet sitter) para o pet identificado abaixo, na frequência e nas condições descritas neste contrato.

2. DADOS DO PET
Nome: {{pet_nome}}
Espécie e raça: {{pet_raca}}
Idade: {{pet_idade}}
Peso: {{pet_peso}} kg
Sexo: {{pet_sexo}}
Castrado: {{pet_castrado}}
Vacinas em dia: {{pet_vacinas}}
Antipulgas e vermífugo em dia: {{pet_antiparasitario}}
Doenças ou condições de saúde: {{pet_doencas}}
Medicações, doses e horários: {{pet_medicacoes}}
Comportamento e cuidados especiais: {{pet_comportamento}}
Veterinário de confiança: {{veterinario}}
Alimentação: {{pet_alimentacao}}
Pode interagir com outros cães na rua: {{pet_interage}}

3. SERVIÇO CONTRATADO
Tipo: {{tipo_servico}}
Endereço: {{endereco_servico}}
Período: {{periodo}}
Frequência e horários: {{frequencia}}
Duração de cada passeio ou visita: {{duracao}}
Acesso ao imóvel (chaves, portaria, senha): {{acesso_imovel}}

4. VALORES E PAGAMENTO
Valor total: R$ {{valor_total}}
Forma de pagamento: {{forma_pagamento}}

5. CONDIÇÕES DO SERVIÇO
• Nos passeios o pet fica sempre na guia, e a CONTRATADA não solta o pet em locais abertos.
• Em calor forte, chuva intensa ou tempestade o passeio pode ser encurtado ou trocado por atividade dentro de casa, sem desconto.
• Chaves e informações de acesso ao imóvel são usadas apenas para o serviço, guardadas com cuidado e devolvidas ao fim do contrato.
• Nas visitas, a CONTRATADA cuida do pet (comida, água, limpeza do espaço dele e companhia). Outras tarefas na casa só se combinadas por escrito.

6. OBRIGAÇÕES DA CONTRATADA
• Cumprir os horários combinados e avisar sobre imprevistos
• Manter o pet seguro durante os passeios e as visitas
• Enviar notícias do pet ao CONTRATANTE durante o período

7. OBRIGAÇÕES DO CONTRATANTE
• Fornecer guia, coleira ou peitoral em bom estado e com identificação
• Deixar ração, medicações e itens de limpeza disponíveis
• Informar sobre medos, fugas anteriores e reação a outros animais
• Manter vacinas, antipulgas e vermífugo em dia

8. SAÚDE E EMERGÊNCIAS
Em caso de mal-estar ou emergência, a CONTRATADA tentará falar primeiro com o CONTRATANTE e, em seguida, com o contato de emergência. Se ninguém for localizado e houver urgência, o CONTRATANTE autoriza a CONTRATADA a levar o pet ao veterinário de confiança informado ou, na falta dele, ao atendimento veterinário mais próximo. As despesas veterinárias, de transporte e de medicação ficam a cargo do CONTRATANTE.

9. LIMITES DE RESPONSABILIDADE
A CONTRATADA não responde por:
• Problemas no imóvel não causados por ela, como falta de luz, água ou defeitos
• Fugas causadas por guia, coleira ou peitoral fornecidos em mau estado
• Doenças pré-existentes ou condições não informadas
• Comportamentos de fuga ou agressividade não informados

10. ALTERAÇÃO E CANCELAMENTO
Mudanças de datas ou cancelamento devem ser comunicados à CONTRATADA o quanto antes. Valores já pagos seguem as condições combinadas no fechamento da venda.

11. FOTOS E VÍDEOS
Autorização para a CONTRATADA publicar fotos e vídeos do pet em suas redes sociais: {{autoriza_imagem}}

12. DADOS PESSOAIS
Os dados informados neste contrato serão usados apenas para prestar o serviço, entrar em contato com o CONTRATANTE e cumprir obrigações legais, nos termos da Lei Geral de Proteção de Dados (Lei nº 13.709/2018). Eles só serão compartilhados quando necessário para o próprio serviço, como em um atendimento veterinário de emergência.

13. DISPOSIÇÕES GERAIS
Este contrato passa a valer a partir do aceite eletrônico do CONTRATANTE, registrado no termo de aceite anexo, que as partes reconhecem como forma válida de assinatura. Fica eleito o foro da comarca de {{loja.cidade}} para resolver qualquer questão sobre este contrato.

Local e data: {{loja.cidade}}, {{data_assinatura}}
```

Campos:

- Nome completo: cliente (obrigatório)
- CPF: loja (obrigatório)
- Endereço completo: cliente (obrigatório)
- Telefone (WhatsApp): cliente (obrigatório)
- E-mail: cliente
- Contato de emergência (nome e telefone): cliente (obrigatório)
- Nome do pet: cliente (obrigatório)
- Espécie e raça: cliente (obrigatório)
- Idade: cliente (obrigatório)
- Peso (kg): cliente
- Sexo: cliente (obrigatório)
- Castrado?: cliente (obrigatório)
- Vacinas em dia?: cliente (obrigatório)
- Antipulgas e vermífugo em dia?: cliente (obrigatório)
- Tem alguma doença ou condição de saúde? Qual?: cliente (obrigatório)
- Toma alguma medicação? Qual, dose e horários: cliente (obrigatório)
- Ração e quantidade por refeição: cliente
- Pode interagir com outros cães na rua?: cliente (obrigatório)
- Comportamento e cuidados especiais: cliente
- Veterinário de confiança (nome e telefone): cliente
- Autoriza fotos e vídeos do pet nas redes sociais da loja?: cliente (obrigatório)
- Tipo: loja (obrigatório)
- Endereço: loja (obrigatório)
- Período: loja (obrigatório)
- Frequência e horários: loja (obrigatório)
- Duração de cada passeio ou visita: loja (obrigatório)
- Acesso ao imóvel (chaves, portaria, senha): cliente
- Valor total: loja (obrigatório)
- Forma de pagamento: loja (obrigatório)
