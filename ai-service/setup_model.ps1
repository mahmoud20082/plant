$ErrorActionPreference = 'Stop'

$modelDirectory = Join-Path $PSScriptRoot 'model'
$modelPath = Join-Path $modelDirectory 'plant_disease.keras'
$classNamesPath = Join-Path $modelDirectory 'class_names.txt'
$labelsPath = Join-Path $modelDirectory 'labels.json'

New-Item -ItemType Directory -Force -Path $modelDirectory | Out-Null

if (-not (Test-Path -LiteralPath $modelPath) -or (Get-Item -LiteralPath $modelPath).Length -lt 1000000) {
    curl.exe --fail --location --retry 3 --output $modelPath `
        'https://huggingface.co/Nefflymicn/PlantVillage-plant-disease-detection/resolve/main/plant_disease_efficientnet.keras'
    if ($LASTEXITCODE -ne 0) { throw 'Could not download the FarmMind plant classifier.' }
}

if (-not (Test-Path -LiteralPath $classNamesPath) -or (Get-Item -LiteralPath $classNamesPath).Length -lt 100) {
    curl.exe --fail --location --retry 3 --output $classNamesPath `
        'https://huggingface.co/Nefflymicn/PlantVillage-plant-disease-detection/resolve/main/class_names.txt'
    if ($LASTEXITCODE -ne 0) { throw 'Could not download the classifier labels.' }
}

$indexedLabels = @{}
foreach ($line in Get-Content -LiteralPath $classNamesPath) {
    if ($line -match '^\s*(\d+)\s*:\s*(.+?)\s*$') {
        $indexedLabels[[int]$Matches[1]] = $Matches[2]
    }
}

if ($indexedLabels.Count -ne 38) {
    throw "Expected 38 class labels, found $($indexedLabels.Count)."
}

$labels = for ($index = 0; $index -lt $indexedLabels.Count; $index++) {
    if (-not $indexedLabels.ContainsKey($index)) { throw "Missing label $index." }
    $indexedLabels[$index]
}

$json = ConvertTo-Json -InputObject @($labels) -Depth 4
[System.IO.File]::WriteAllText($labelsPath, $json, [System.Text.UTF8Encoding]::new($false))
Write-Host "Model and $($labels.Count) labels are ready in $modelDirectory"
