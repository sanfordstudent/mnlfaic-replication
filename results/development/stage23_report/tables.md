
### Table 1. Coverage and calibration for impact and item-covariate effects, averaged over the 72 factorial conditions

|Method                     | Impact cov. (sym)| Impact cov. (eq)| Effects cov. (sym)| Effects cov. (eq)| Effects: 5th pct. cov. (sym)| Effects SE/SD| Effects width (sym)|
|:--------------------------|-----------------:|----------------:|------------------:|-----------------:|----------------------------:|-------------:|-------------------:|
|Null-centered              |             0.938|            0.934|              0.888|             0.888|                        0.755|         0.916|               0.079|
|Estimate-centered          |             0.948|            0.936|              0.973|             0.883|                        0.914|         1.137|               0.107|
|Threshold √(2 log log N) |             0.946|            0.938|              0.940|             0.886|                        0.867|         1.005|               0.093|
|Threshold √(log N)       |             0.944|            0.939|              0.923|             0.890|                        0.825|         0.977|               0.087|
|Threshold κ = 3           |             0.943|            0.939|              0.916|             0.890|                        0.810|         0.965|               0.085|
|Threshold √(2 log JC)    |             0.943|            0.938|              0.913|             0.889|                        0.808|         0.960|               0.084|
|Oracle                     |             0.947|            0.945|              0.940|             0.932|                        0.891|         1.000|               0.093| 

### Table 1b. Impact and item-covariate effects by share of items with residual DIF, averaged over the 36 factorial conditions with each share

| Share|Method                     | Impact cov. (sym)| Impact cov. (eq)| Effects cov. (sym)| Effects cov. (eq)| Effects: 5th pct. cov. (sym)| Effects SE/SD| Effects width (sym)|
|-----:|:--------------------------|-----------------:|----------------:|------------------:|-----------------:|----------------------------:|-------------:|-------------------:|
|   0.1|Null-centered              |             0.946|            0.943|              0.925|             0.925|                        0.876|         0.966|               0.076|
|   0.1|Estimate-centered          |             0.953|            0.941|              0.982|             0.899|                        0.956|         1.146|               0.098|
|   0.1|Threshold √(2 log log N) |             0.950|            0.944|              0.952|             0.915|                        0.919|         1.019|               0.085|
|   0.1|Threshold √(log N)       |             0.948|            0.946|              0.941|             0.925|                        0.905|         0.996|               0.081|
|   0.1|Threshold κ = 3           |             0.948|            0.945|              0.938|             0.925|                        0.896|         0.989|               0.080|
|   0.1|Threshold √(2 log JC)    |             0.948|            0.946|              0.936|             0.925|                        0.892|         0.986|               0.079|
|   0.1|Oracle                     |             0.948|            0.947|              0.948|             0.944|                        0.933|         1.007|               0.083|
|   0.3|Null-centered              |             0.929|            0.925|              0.851|             0.851|                        0.657|         0.858|               0.081|
|   0.3|Estimate-centered          |             0.943|            0.930|              0.964|             0.868|                        0.847|         1.121|               0.115|
|   0.3|Threshold √(2 log log N) |             0.942|            0.932|              0.928|             0.856|                        0.783|         0.983|               0.100|
|   0.3|Threshold √(log N)       |             0.939|            0.932|              0.905|             0.856|                        0.731|         0.937|               0.093|
|   0.3|Threshold κ = 3           |             0.938|            0.932|              0.895|             0.855|                        0.713|         0.924|               0.090|
|   0.3|Threshold √(2 log JC)    |             0.937|            0.931|              0.889|             0.854|                        0.701|         0.912|               0.089|
|   0.3|Oracle                     |             0.945|            0.944|              0.931|             0.919|                        0.857|         0.989|               0.102| 

### Table 2. Residual-DIF inference by share of items with residual DIF, averaged over the 36 factorial conditions with each share (symmetric intervals)

| Share|Method                     | Cov. (DIF = 0)| Cov. (DIF ≠ 0)| Type I (p < .05)| Power (p < .05)| BH FDR| BH power|
|-----:|:--------------------------|--------------:|----------------:|----------------:|---------------:|------:|--------:|
|   0.1|Null-centered              |          0.955|            0.949|            0.043|           0.753|  0.039|    0.401|
|   0.1|Estimate-centered          |          0.960|            0.955|            0.041|           0.751|  0.022|    0.404|
|   0.1|Threshold √(2 log log N) |          0.957|            0.953|            0.039|           0.746|  0.025|    0.414|
|   0.1|Threshold √(log N)       |          0.956|            0.952|            0.043|           0.753|  0.027|    0.416|
|   0.1|Threshold κ = 3           |          0.956|            0.952|            0.043|           0.754|  0.031|    0.406|
|   0.1|Threshold √(2 log JC)    |          0.956|            0.952|            0.043|           0.754|  0.035|    0.398|
|   0.1|Oracle                     |          0.956|            0.953|            0.043|           0.753|  0.037|    0.412|
|   0.3|Null-centered              |          0.952|            0.943|            0.047|           0.721|  0.038|    0.474|
|   0.3|Estimate-centered          |          0.959|            0.951|            0.044|           0.712|  0.021|    0.457|
|   0.3|Threshold √(2 log log N) |          0.956|            0.950|            0.041|           0.708|  0.024|    0.471|
|   0.3|Threshold √(log N)       |          0.954|            0.949|            0.046|           0.720|  0.029|    0.474|
|   0.3|Threshold κ = 3           |          0.954|            0.948|            0.046|           0.721|  0.034|    0.468|
|   0.3|Threshold √(2 log JC)    |          0.953|            0.948|            0.046|           0.721|  0.035|    0.470|
|   0.3|Oracle                     |          0.956|            0.951|            0.044|           0.711|  0.032|    0.464| 

### Table 3. Item-covariate effects: symmetric-interval coverage by design factor (marginal means)

|Factor             |Level    | Null-centered| Estimate-centered| Threshold √(2 log log N)| Threshold √(log N)| Threshold κ = 3| Oracle|
|:------------------|:--------|-------------:|-----------------:|--------------------------:|--------------------:|----------------:|------:|
|J (items)          |40       |         0.884|             0.972|                      0.936|                0.917|            0.910|  0.936|
|J (items)          |267      |         0.892|             0.974|                      0.944|                0.929|            0.923|  0.943|
|N (persons)        |600      |         0.891|             0.974|                      0.943|                0.925|            0.914|  0.940|
|N (persons)        |1190     |         0.887|             0.972|                      0.940|                0.925|            0.919|  0.941|
|N (persons)        |2400     |         0.886|             0.973|                      0.937|                0.920|            0.917|  0.938|
|Residual-DIF share |0.1      |         0.925|             0.982|                      0.952|                0.941|            0.938|  0.948|
|Residual-DIF share |0.3      |         0.851|             0.964|                      0.928|                0.905|            0.895|  0.931|
|Residual-DIF size  |boundary |         0.896|             0.976|                      0.940|                0.920|            0.912|  0.937|
|Residual-DIF size  |large    |         0.890|             0.977|                      0.949|                0.935|            0.930|  0.946|
|Residual-DIF size  |mixed    |         0.878|             0.966|                      0.930|                0.914|            0.908|  0.936|
|Share positive     |0.5      |         0.892|             0.974|                      0.942|                0.927|            0.920|  0.942|
|Share positive     |0.75     |         0.883|             0.972|                      0.937|                0.920|            0.912|  0.937| 

### Table 4. Item-covariate effects: symmetric coverage by test length, residual-DIF share, and sign balance

|   J| Share| Share positive| Estimate-centered| Threshold √(2 log log N)| Threshold κ = 3| Oracle|
|---:|-----:|--------------:|-----------------:|--------------------------:|----------------:|------:|
|  40|   0.1|           0.50|             0.981|                      0.951|            0.936|  0.948|
|  40|   0.1|           0.75|             0.983|                      0.951|            0.936|  0.948|
|  40|   0.3|           0.50|             0.964|                      0.927|            0.893|  0.930|
|  40|   0.3|           0.75|             0.960|                      0.914|            0.874|  0.918|
| 267|   0.1|           0.50|             0.982|                      0.953|            0.940|  0.949|
| 267|   0.1|           0.75|             0.983|                      0.952|            0.940|  0.949|
| 267|   0.3|           0.50|             0.969|                      0.938|            0.913|  0.941|
| 267|   0.3|           0.75|             0.962|                      0.932|            0.901|  0.935| 

### Table 5. Impact (latent-mean differences): estimator bias (in SDs), SE calibration, and coverage; threshold √(2 log log N), symmetric intervals

|   J| Share| Share positive| Bias/SD female| Bias/SD age| SE/SD| Coverage (sym)|
|---:|-----:|--------------:|--------------:|-----------:|-----:|--------------:|
|  40|   0.1|           0.50|          0.082|      -0.055| 1.010|          0.952|
|  40|   0.1|           0.75|         -0.081|      -0.157| 0.995|          0.948|
|  40|   0.3|           0.50|          0.071|      -0.014| 0.997|          0.952|
|  40|   0.3|           0.75|         -0.423|      -0.549| 0.996|          0.933|
| 267|   0.1|           0.50|          0.029|      -0.073| 1.002|          0.949|
| 267|   0.1|           0.75|         -0.087|      -0.205| 0.995|          0.949|
| 267|   0.3|           0.50|          0.053|      -0.081| 0.997|          0.951|
| 267|   0.3|           0.75|         -0.442|      -0.559| 1.003|          0.934| 

### Table 6. Threshold selection: how often the centering zeroes exactly the true set of DIF-free cells

|Method                     |Size     | Exact zero set recovered| True DIF treated as 0 (per rep)| Null DIF kept nonzero (per rep)|
|:--------------------------|:--------|------------------------:|-------------------------------:|-------------------------------:|
|Threshold √(2 log log N) |large    |                     0.02|                            8.23|                            9.76|
|Threshold √(2 log log N) |boundary |                     0.00|                           22.68|                            9.72|
|Threshold √(2 log log N) |mixed    |                     0.00|                           20.89|                            9.73|
|Threshold √(log N)       |large    |                     0.01|                           15.66|                            1.44|
|Threshold √(log N)       |boundary |                     0.00|                           39.92|                            1.44|
|Threshold √(log N)       |mixed    |                     0.00|                           29.85|                            1.48|
|Threshold κ = 3           |large    |                     0.01|                           20.82|                            0.49|
|Threshold κ = 3           |boundary |                     0.00|                           47.17|                            0.49|
|Threshold κ = 3           |mixed    |                     0.00|                           34.55|                            0.51|
|Threshold √(2 log JC)    |large    |                     0.01|                           26.91|                            0.12|
|Threshold √(2 log JC)    |boundary |                     0.00|                           54.10|                            0.12|
|Threshold √(2 log JC)    |mixed    |                     0.00|                           40.56|                            0.14| 

### Table 7. Impact and item-covariate effects: coverage by the size of the point estimator's bias (|bias| / empirical SD)

|Method                     |Band       | Cells| Coverage (eq)| Coverage (sym)|
|:--------------------------|:----------|-----:|-------------:|--------------:|
|Estimate-centered          |< 0.25     |   363|         0.909|          0.979|
|Estimate-centered          |0.25–0.5 |   189|         0.895|          0.978|
|Estimate-centered          |0.5–1    |   142|         0.877|          0.953|
|Estimate-centered          |> 1        |    26|         0.763|          0.832|
|Threshold √(2 log log N) |< 0.25     |   363|         0.913|          0.959|
|Threshold √(2 log log N) |0.25–0.5 |   189|         0.898|          0.949|
|Threshold √(2 log log N) |0.5–1    |   142|         0.878|          0.917|
|Threshold √(2 log log N) |> 1        |    26|         0.746|          0.764|
|Threshold κ = 3           |< 0.25     |   363|         0.922|          0.945|
|Threshold κ = 3           |0.25–0.5 |   189|         0.906|          0.931|
|Threshold κ = 3           |0.5–1    |   142|         0.872|          0.891|
|Threshold κ = 3           |> 1        |    26|         0.694|          0.695|
|Oracle                     |< 0.25     |   363|         0.940|          0.950|
|Oracle                     |0.25–0.5 |   189|         0.937|          0.945|
|Oracle                     |0.5–1    |   142|         0.928|          0.930|
|Oracle                     |> 1        |    26|         0.874|          0.848| 

### Table 8. Item-covariate effects (symmetric coverage) by the identification margin ρ of the true residual-DIF pattern (correlation of ρ with √(2 log log N) coverage across conditions: -0.76)

|Margin ρ (max over covariates) | Conditions| Estimate-centered| Threshold √(2 log log N)| Threshold κ = 3| Oracle| Impact cov. (√(2 log log N))|
|:-------------------------------|----------:|-----------------:|--------------------------:|----------------:|------:|------------------------------:|
|≤ 0.2                         |         39|             0.982|                      0.952|            0.936|  0.948|                          0.950|
|0.2–0.4                       |         21|             0.972|                      0.941|            0.917|  0.941|                          0.944|
|0.4–0.6                       |          9|             0.948|                      0.904|            0.861|  0.915|                          0.938|
|> 0.6                           |          3|             0.937|                      0.879|            0.833|  0.900|                          0.931| 

### Table 9. Residual DIF: p-values on the logit scale (used by the package) vs. the difficulty scale, by share of items with residual DIF

| Share|Method                     | Type I, logit| Type I, difficulty| Power, logit| Power, difficulty| BH FDR, logit| BH FDR, difficulty| BH power, logit| BH power, difficulty|
|-----:|:--------------------------|-------------:|------------------:|------------:|-----------------:|-------------:|------------------:|---------------:|--------------------:|
|   0.1|Null-centered              |         0.043|              0.044|        0.753|             0.756|         0.039|              0.048|           0.401|                0.454|
|   0.1|Estimate-centered          |         0.041|              0.038|        0.751|             0.741|         0.022|              0.029|           0.404|                0.408|
|   0.1|Threshold √(2 log log N) |         0.039|              0.042|        0.746|             0.751|         0.025|              0.033|           0.414|                0.418|
|   0.1|Threshold √(log N)       |         0.043|              0.043|        0.753|             0.755|         0.027|              0.038|           0.416|                0.427|
|   0.1|Threshold κ = 3           |         0.043|              0.043|        0.754|             0.755|         0.031|              0.044|           0.406|                0.443|
|   0.1|Threshold √(2 log JC)    |         0.043|              0.043|        0.754|             0.755|         0.035|              0.044|           0.398|                0.443|
|   0.1|Oracle                     |         0.043|              0.043|        0.753|             0.745|         0.037|              0.046|           0.412|                0.420|
|   0.3|Null-centered              |         0.047|              0.047|        0.721|             0.723|         0.038|              0.043|           0.474|                0.513|
|   0.3|Estimate-centered          |         0.044|              0.039|        0.712|             0.703|         0.021|              0.023|           0.457|                0.458|
|   0.3|Threshold √(2 log log N) |         0.041|              0.043|        0.708|             0.712|         0.024|              0.026|           0.471|                0.468|
|   0.3|Threshold √(log N)       |         0.046|              0.045|        0.720|             0.719|         0.029|              0.035|           0.474|                0.492|
|   0.3|Threshold κ = 3           |         0.046|              0.045|        0.721|             0.720|         0.034|              0.039|           0.468|                0.505|
|   0.3|Threshold √(2 log JC)    |         0.046|              0.046|        0.721|             0.721|         0.035|              0.039|           0.470|                0.506|
|   0.3|Oracle                     |         0.044|              0.043|        0.711|             0.703|         0.032|              0.036|           0.464|                0.466| 

### Table 10. Residual DIF by the item's slope: logit- vs. difficulty-scale p-values, threshold √(2 log log N)

|Item slope (thirds) | Cells| Type I, logit| Type I, difficulty| Power, logit| Power, difficulty| BH flag rate, DIF ≠ 0, logit| BH flag rate, DIF ≠ 0, difficulty|
|:-------------------|-----:|-------------:|------------------:|------------:|-----------------:|------------------------------:|-----------------------------------:|
|low                 |  7416|         0.039|              0.042|        0.738|             0.746|                          0.509|                               0.516|
|middle              |  7344|         0.040|              0.042|        0.703|             0.709|                          0.474|                               0.476|
|high                |  7344|         0.041|              0.042|        0.710|             0.711|                          0.488|                               0.480| 
