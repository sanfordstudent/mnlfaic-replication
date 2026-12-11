# PREVIC analysis

*MNLFAic 0.1.1 (commit 5671804); 2026-12-02 11:19:29.*

### Impact on the latent mean (latent SD per unit of the person covariate)

|       |covariate |   est|    se| ci_low| ci_high|     p|
|:------|:---------|-----:|-----:|------:|-------:|-----:|
|female |female    | 0.054| 0.058| -0.060|   0.167| 0.359|
|age    |age       | 0.602| 0.036|  0.531|   0.673| 0.000|

### Impact on the latent log-variance (Stage-1 Wald intervals)

|covariate |    est|    se| ci_low| ci_high|     p|
|:---------|------:|-----:|------:|-------:|-----:|
|female    | -0.042| 0.087| -0.212|   0.128| 0.627|
|age       | -0.070| 0.043| -0.154|   0.013| 0.099|

### Item-covariate effects (difficulty shifts in latent SD, + = harder; part of speech effect-coded)

|               |covariate |term          |    est|    se| ci_low| ci_high|     p|
|:--------------|:---------|:-------------|------:|-----:|------:|-------:|-----:|
|aoa            |female    |aoa           | -0.005| 0.012| -0.031|   0.021| 0.724|
|pos_adjective  |female    |pos_adjective | -0.060| 0.015| -0.090|  -0.030| 0.000|
|pos_verb       |female    |pos_verb      |  0.006| 0.014| -0.022|   0.034| 0.675|
|pos_noun       |female    |pos_noun      |  0.054| 0.013|  0.026|   0.081| 0.000|
|aoa1           |age       |aoa           |  0.016| 0.007|  0.002|   0.030| 0.029|
|pos_adjective1 |age       |pos_adjective | -0.015| 0.009| -0.033|   0.004| 0.127|
|pos_verb1      |age       |pos_verb      |  0.030| 0.009|  0.008|   0.052| 0.005|
|pos_noun1      |age       |pos_noun      | -0.015| 0.009| -0.038|   0.007| 0.194|

### Joint tests of part of speech

|covariate |variable | df|   stat| p_boot| p_chisq|
|:---------|:--------|--:|------:|------:|-------:|
|female    |pos      |  2| 21.207|  0.000|   0.000|
|age       |pos      |  2| 10.808|  0.022|   0.004|

### Impact for a word of each class without residual DIF

|               |covariate |term          |   est|    se| ci_low| ci_high|     p|
|:--------------|:---------|:-------------|-----:|-----:|------:|-------:|-----:|
|pos_adjective  |female    |pos_adjective | 0.113| 0.061| -0.005|   0.231| 0.060|
|pos_noun       |female    |pos_noun      | 0.000| 0.059| -0.116|   0.116| 0.997|
|pos_verb       |female    |pos_verb      | 0.048| 0.060| -0.069|   0.164| 0.431|
|pos_adjective1 |age       |pos_adjective | 0.617| 0.038|  0.543|   0.690| 0.000|
|pos_noun1      |age       |pos_noun      | 0.617| 0.037|  0.543|   0.691| 0.000|
|pos_verb1      |age       |pos_verb      | 0.572| 0.037|  0.498|   0.646| 0.000|

### Decomposition of total DIF across words

|covariate | sd_total| sd_explained| share_explained| share_explained_noise_corrected|
|:---------|--------:|------------:|---------------:|-------------------------------:|
|female    |    0.358|        0.046|           0.016|                           0.019|
|age       |    0.205|        0.024|           0.013|                           0.016|

### Residual DIF flags (BH 5% over all word x covariate cells)

|covariate | flagged| harder| easier|
|:---------|-------:|------:|------:|
|female    |      60|     30|     30|
|age       |      69|     17|     52|

### Flagged residual DIF by part of speech and direction

|covariate |pos       |direction |  n|
|:---------|:---------|:---------|--:|
|female    |adjective |easier    |  8|
|female    |adjective |harder    |  4|
|female    |noun      |easier    | 16|
|female    |noun      |harder    | 19|
|female    |verb      |easier    |  6|
|female    |verb      |harder    |  7|
|age       |adjective |easier    | 11|
|age       |adjective |harder    |  3|
|age       |noun      |easier    | 26|
|age       |noun      |harder    | 10|
|age       |verb      |easier    | 15|
|age       |verb      |harder    |  4|

### Flagged words

|covariate |pos       |item          |english           |  total| explained| residual| residual_ci_low| residual_ci_high| residual_p_bh|
|:---------|:---------|:-------------|:-----------------|------:|---------:|--------:|---------------:|----------------:|-------------:|
|female    |adjective |bildhübsch    |ravishing         | -1.368|    -0.060|   -1.308|          -1.855|           -0.761|         0.000|
|female    |adjective |bequem        |convenient        | -0.578|    -0.057|   -0.521|          -0.892|           -0.150|         0.033|
|female    |adjective |herzlich      |hearty            | -0.568|    -0.059|   -0.509|          -0.799|           -0.219|         0.005|
|female    |adjective |peinlich      |embarrassing      | -0.518|    -0.059|   -0.459|          -0.812|           -0.107|         0.041|
|female    |adjective |weiblich      |female            | -0.499|    -0.059|   -0.440|          -0.637|           -0.244|         0.000|
|female    |adjective |mutlos        |disheartened      | -0.450|    -0.060|   -0.389|          -0.610|           -0.169|         0.007|
|female    |adjective |eitel         |vain              | -0.407|    -0.063|   -0.344|          -0.538|           -0.149|         0.006|
|female    |adjective |sprachlos     |speechless        | -0.341|    -0.060|   -0.282|          -0.472|           -0.092|         0.020|
|female    |adjective |speziell      |special           |  0.204|    -0.064|    0.268|           0.100|            0.436|         0.011|
|female    |adjective |optimal       |optimal           |  0.232|    -0.066|    0.297|           0.107|            0.488|         0.016|
|female    |adjective |exakt         |exact             |  0.251|    -0.068|    0.319|           0.133|            0.505|         0.008|
|female    |adjective |abseits       |away from         |  0.961|    -0.064|    1.025|           0.725|            1.325|         0.000|
|female    |noun      |Tänzer        |dancer            | -0.933|     0.057|   -0.990|          -1.362|           -0.619|         0.000|
|female    |noun      |Mode          |fashion           | -0.631|     0.048|   -0.680|          -0.882|           -0.478|         0.000|
|female    |noun      |Orchidee      |orchid            | -0.609|     0.045|   -0.653|          -1.045|           -0.262|         0.008|
|female    |noun      |Drama         |tragedy           | -0.557|     0.048|   -0.604|          -0.807|           -0.402|         0.000|
|female    |noun      |Lilie         |lily              | -0.518|     0.050|   -0.568|          -0.819|           -0.317|         0.000|
|female    |noun      |Chor          |choir             | -0.515|     0.053|   -0.568|          -0.832|           -0.304|         0.001|
|female    |noun      |Appetit       |appetite          | -0.464|     0.058|   -0.522|          -0.934|           -0.109|         0.048|
|female    |noun      |Geburt        |birth             | -0.381|     0.057|   -0.438|          -0.778|           -0.098|         0.045|
|female    |noun      |Song          |song              | -0.365|     0.046|   -0.412|          -0.707|           -0.117|         0.034|
|female    |noun      |Kummer        |worries           | -0.311|     0.058|   -0.369|          -0.531|           -0.206|         0.000|
|female    |noun      |Komma         |comma             | -0.312|     0.055|   -0.367|          -0.614|           -0.120|         0.019|
|female    |noun      |Nelke         |carnation         | -0.316|     0.051|   -0.366|          -0.596|           -0.137|         0.012|
|female    |noun      |Erholung      |relaxation        | -0.303|     0.048|   -0.351|          -0.525|           -0.177|         0.001|
|female    |noun      |Gefühl        |feeling           | -0.278|     0.059|   -0.338|          -0.570|           -0.106|         0.026|
|female    |noun      |Beratung      |consultation      | -0.240|     0.044|   -0.284|          -0.474|           -0.094|         0.020|
|female    |noun      |Unsicherheit  |lack of assurance | -0.182|     0.050|   -0.232|          -0.405|           -0.059|         0.042|
|female    |noun      |Anzahl        |quantity          |  0.268|     0.054|    0.214|           0.052|            0.377|         0.048|
|female    |noun      |Risiko        |risk              |  0.401|     0.051|    0.350|           0.200|            0.499|         0.000|
|female    |noun      |Formel        |formula           |  0.459|     0.045|    0.414|           0.130|            0.697|         0.024|
|female    |noun      |Mathematiker  |mathematician     |  0.558|     0.060|    0.498|           0.133|            0.862|         0.036|
|female    |noun      |Million       |million           |  0.602|     0.050|    0.552|           0.259|            0.846|         0.003|
|female    |noun      |Tonne         |ton               |  0.635|     0.062|    0.573|           0.149|            0.998|         0.041|
|female    |noun      |Ventilator    |ventilator        |  0.636|     0.055|    0.581|           0.251|            0.912|         0.005|
|female    |noun      |Prozent       |percent           |  0.675|     0.046|    0.629|           0.364|            0.893|         0.000|
|female    |noun      |System        |system            |  0.687|     0.047|    0.640|           0.428|            0.851|         0.000|
|female    |noun      |Jaguar        |jaguar            |  0.696|     0.051|    0.645|           0.319|            0.970|         0.001|
|female    |noun      |Flunder       |flounder          |  0.756|     0.053|    0.702|           0.318|            1.087|         0.001|
|female    |noun      |Ruine         |ruin              |  0.783|     0.056|    0.728|           0.486|            0.969|         0.000|
|female    |noun      |Flagge        |flag              |  0.793|     0.057|    0.736|           0.342|            1.131|         0.000|
|female    |noun      |Kajak         |kayak             |  0.855|     0.048|    0.808|           0.353|            1.263|         0.004|
|female    |noun      |Kapitän       |captain           |  0.973|     0.066|    0.908|           0.547|            1.269|         0.000|
|female    |noun      |Benzin        |petrol            |  1.018|     0.057|    0.961|           0.563|            1.359|         0.000|
|female    |noun      |Zange         |pliers            |  1.146|     0.060|    1.086|           0.633|            1.539|         0.000|
|female    |noun      |Python        |python            |  1.232|     0.048|    1.184|           0.725|            1.643|         0.000|
|female    |noun      |Satellit      |satellite         |  1.848|     0.047|    1.801|           1.389|            2.212|         0.000|
|female    |verb      |heiraten      |marry             | -0.872|     0.009|   -0.882|          -1.339|           -0.424|         0.000|
|female    |verb      |verloben      |get engaged       | -0.742|     0.005|   -0.747|          -0.965|           -0.528|         0.000|
|female    |verb      |stricken      |knit              | -0.706|     0.015|   -0.720|          -1.018|           -0.423|         0.000|
|female    |verb      |melden        |register          | -0.439|     0.010|   -0.448|          -0.735|           -0.161|         0.014|
|female    |verb      |betonen       |emphasize         | -0.257|     0.004|   -0.261|          -0.420|           -0.101|         0.011|
|female    |verb      |pflegen       |attend to         | -0.215|     0.010|   -0.225|          -0.392|           -0.057|         0.041|
|female    |verb      |herstellen    |produce           |  0.314|     0.007|    0.307|           0.090|            0.525|         0.034|
|female    |verb      |jagen         |hunt              |  0.397|     0.014|    0.383|           0.094|            0.672|         0.048|
|female    |verb      |abhauen       |run away          |  0.436|     0.011|    0.425|           0.117|            0.733|         0.036|
|female    |verb      |verwesen      |decompose         |  0.508|    -0.001|    0.509|           0.208|            0.810|         0.008|
|female    |verb      |rosten        |rust              |  0.529|     0.008|    0.522|           0.328|            0.716|         0.000|
|female    |verb      |hämmern       |hammer            |  0.931|     0.016|    0.915|           0.521|            1.309|         0.000|
|female    |verb      |kicken        |kick              |  1.559|     0.013|    1.546|           0.979|            2.113|         0.000|
|age       |adjective |peinlich      |embarrassing      | -0.672|    -0.016|   -0.656|          -0.945|           -0.368|         0.000|
|age       |adjective |alphabetisch  |alphabetic        | -0.672|    -0.018|   -0.654|          -0.885|           -0.423|         0.000|
|age       |adjective |sechzig       |sixty             | -0.575|    -0.031|   -0.544|          -0.815|           -0.272|         0.000|
|age       |adjective |unfair        |unfair            | -0.448|    -0.021|   -0.426|          -0.695|           -0.158|         0.008|
|age       |adjective |allergisch    |allergic          | -0.352|    -0.001|   -0.351|          -0.516|           -0.186|         0.000|
|age       |adjective |abseits       |away from         | -0.319|     0.001|   -0.320|          -0.510|           -0.129|         0.002|
|age       |adjective |freiwillig    |voluntary         | -0.340|    -0.021|   -0.319|          -0.497|           -0.141|         0.001|
|age       |adjective |blind         |blind             | -0.347|    -0.030|   -0.318|          -0.489|           -0.146|         0.000|
|age       |adjective |neidisch      |envious           | -0.309|    -0.017|   -0.292|          -0.418|           -0.166|         0.000|
|age       |adjective |ehrlich       |honest            | -0.310|    -0.030|   -0.279|          -0.498|           -0.061|         0.030|
|age       |adjective |feige         |fig               | -0.260|    -0.032|   -0.229|          -0.377|           -0.081|         0.012|
|age       |adjective |besorgt       |worried           |  0.157|    -0.018|    0.175|           0.088|            0.262|         0.005|
|age       |adjective |mager         |skinny            |  0.192|    -0.026|    0.218|           0.109|            0.326|         0.005|
|age       |adjective |passiv        |passive           |  0.237|     0.017|    0.220|           0.104|            0.336|         0.010|
|age       |noun      |Lineal        |ruler             | -0.851|    -0.037|   -0.815|          -1.201|           -0.428|         0.000|
|age       |noun      |Labyrinth     |labyrinth         | -0.736|    -0.018|   -0.718|          -1.050|           -0.385|         0.001|
|age       |noun      |Komma         |comma             | -0.717|    -0.020|   -0.697|          -0.906|           -0.488|         0.000|
|age       |noun      |Million       |million           | -0.602|    -0.002|   -0.600|          -0.834|           -0.365|         0.000|
|age       |noun      |Tennis        |tennis            | -0.534|    -0.023|   -0.511|          -0.770|           -0.252|         0.000|
|age       |noun      |Politik       |politics          | -0.494|     0.010|   -0.503|          -0.738|           -0.268|         0.000|
|age       |noun      |Juni          |june              | -0.527|    -0.033|   -0.494|          -0.807|           -0.181|         0.005|
|age       |noun      |Paris         |paris             | -0.486|    -0.002|   -0.483|          -0.680|           -0.286|         0.000|
|age       |noun      |Locher        |hole puncher      | -0.499|    -0.022|   -0.477|          -0.776|           -0.178|         0.005|
|age       |noun      |Mathematiker  |mathematician     | -0.455|    -0.039|   -0.416|          -0.681|           -0.152|         0.005|
|age       |noun      |Python        |python            | -0.401|     0.003|   -0.405|          -0.684|           -0.125|         0.018|
|age       |noun      |Hamburger     |hamburger         | -0.410|    -0.009|   -0.400|          -0.688|           -0.113|         0.020|
|age       |noun      |Abitur        |abitur            | -0.368|     0.008|   -0.377|          -0.568|           -0.185|         0.002|
|age       |noun      |Versager      |failure           | -0.364|    -0.001|   -0.362|          -0.559|           -0.166|         0.001|
|age       |noun      |Virus         |virus             | -0.328|     0.013|   -0.342|          -0.508|           -0.176|         0.000|
|age       |noun      |Lerche        |lard              | -0.346|    -0.011|   -0.336|          -0.553|           -0.119|         0.006|
|age       |noun      |Orchidee      |orchid            | -0.313|     0.014|   -0.327|          -0.588|           -0.066|         0.035|
|age       |noun      |Prozent       |percent           | -0.316|     0.008|   -0.324|          -0.497|           -0.151|         0.000|
|age       |noun      |Niete         |rivet             | -0.318|    -0.007|   -0.311|          -0.487|           -0.135|         0.002|
|age       |noun      |Vollmond      |full moon         | -0.320|    -0.026|   -0.294|          -0.511|           -0.078|         0.020|
|age       |noun      |Spende        |donation          | -0.271|    -0.014|   -0.257|          -0.382|           -0.132|         0.000|
|age       |noun      |Krise         |crisis            | -0.239|    -0.001|   -0.238|          -0.435|           -0.042|         0.042|
|age       |noun      |Satellit      |satellite         | -0.230|     0.006|   -0.236|          -0.435|           -0.037|         0.045|
|age       |noun      |Ahorn         |maple             | -0.228|    -0.017|   -0.211|          -0.375|           -0.048|         0.029|
|age       |noun      |Gerechtigkeit |justice           | -0.173|    -0.007|   -0.166|          -0.277|           -0.055|         0.014|
|age       |noun      |Panik         |panic             | -0.168|    -0.006|   -0.161|          -0.280|           -0.042|         0.021|
|age       |noun      |Wirkung       |effect            |  0.112|     0.001|    0.112|           0.031|            0.192|         0.042|
|age       |noun      |Zustand       |condition         |  0.117|    -0.004|    0.121|           0.038|            0.203|         0.037|
|age       |noun      |Wert          |worth             |  0.089|    -0.031|    0.121|           0.037|            0.204|         0.035|
|age       |noun      |Alltag        |daily routine     |  0.124|    -0.012|    0.136|           0.054|            0.218|         0.014|
|age       |noun      |Bereich       |area              |  0.135|    -0.009|    0.144|           0.062|            0.226|         0.013|
|age       |noun      |Alternative   |alternative       |  0.189|     0.009|    0.180|           0.074|            0.285|         0.015|
|age       |noun      |Zucchini      |zucchini          |  0.223|    -0.026|    0.249|           0.082|            0.416|         0.046|
|age       |noun      |Sache         |issue             |  0.224|    -0.036|    0.260|           0.113|            0.406|         0.020|
|age       |noun      |Markt         |market            |  0.305|    -0.031|    0.337|           0.206|            0.467|         0.000|
|age       |noun      |Appetit       |appetite          |  0.308|    -0.030|    0.338|           0.142|            0.534|         0.035|
|age       |verb      |kicken        |kick              | -0.629|     0.007|   -0.636|          -0.992|           -0.280|         0.002|
|age       |verb      |angeben       |specify           | -0.458|     0.019|   -0.477|          -0.642|           -0.312|         0.000|
|age       |verb      |anlügen       |lie               | -0.445|     0.005|   -0.450|          -0.676|           -0.225|         0.002|
|age       |verb      |heiraten      |marry             | -0.411|     0.019|   -0.431|          -0.730|           -0.132|         0.020|
|age       |verb      |melden        |register          | -0.387|     0.017|   -0.404|          -0.609|           -0.200|         0.000|
|age       |verb      |mieten        |rent              | -0.285|     0.039|   -0.324|          -0.482|           -0.166|         0.000|
|age       |verb      |ignorieren    |ignore            | -0.239|     0.043|   -0.282|          -0.446|           -0.118|         0.002|
|age       |verb      |vermieten     |rent out          | -0.237|     0.040|   -0.277|          -0.442|           -0.112|         0.005|
|age       |verb      |ausreden      |finish speaking   | -0.230|     0.029|   -0.259|          -0.418|           -0.101|         0.004|
|age       |verb      |verloben      |get engaged       | -0.189|     0.034|   -0.223|          -0.356|           -0.090|         0.004|
|age       |verb      |sparen        |save              | -0.196|     0.023|   -0.219|          -0.364|           -0.074|         0.013|
|age       |verb      |bereuen       |regret            | -0.163|     0.046|   -0.209|          -0.329|           -0.090|         0.001|
|age       |verb      |kündigen      |give notice       | -0.105|     0.051|   -0.156|          -0.275|           -0.037|         0.035|
|age       |verb      |beweisen      |prove             | -0.116|     0.035|   -0.151|          -0.266|           -0.035|         0.036|
|age       |verb      |verzichten    |renounce          | -0.106|     0.022|   -0.128|          -0.225|           -0.031|         0.035|
|age       |verb      |pflegen       |attend to         |  0.172|     0.018|    0.153|           0.064|            0.243|         0.023|
|age       |verb      |anbieten      |offer             |  0.227|     0.019|    0.208|           0.124|            0.292|         0.000|
|age       |verb      |stürzen       |fall down         |  0.235|     0.006|    0.229|           0.099|            0.358|         0.020|
|age       |verb      |harken        |rake              |  0.271|     0.033|    0.237|           0.084|            0.391|         0.040|

### Tolerance: same-signed residual-DIF words each group could absorb, all other words DIF-free

|group           | n_items| by_lambda| random_median| random_p05|
|:---------------|-------:|---------:|-------------:|----------:|
|aoa lowest 10%  |      27|        27|            27|         27|
|aoa highest 10% |      28|        28|            28|         28|
|pos=adjective   |      62|        25|            31|         29|
|pos=noun        |     137|        52|            68|         65|
|pos=verb        |      68|        27|            33|         32|
