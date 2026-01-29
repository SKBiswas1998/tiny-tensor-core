# Build script for Tiny Tensor Core
# Requires: iverilog, sv2v in PATH

$ErrorActionPreference = "Stop"

Write-Host "???????????????????????????????????????????????????????????" -ForegroundColor Cyan
Write-Host "  Building Tiny Tensor Core" -ForegroundColor Cyan
Write-Host "???????????????????????????????????????????????????????????" -ForegroundColor Cyan
Write-Host ""

# Check tools
$env:PATH = "C:\iverilog\bin;$env:USERPROFILE\sv2v\sv2v-Windows;$env:PATH"

try {
    $null = Get-Command sv2v -ErrorAction Stop
    $null = Get-Command iverilog -ErrorAction Stop
    Write-Host "? Tools found (sv2v, iverilog)" -ForegroundColor Green
} catch {
    Write-Host "? Required tools not found!" -ForegroundColor Red
    Write-Host "  Please install: sv2v, iverilog" -ForegroundColor Yellow
    exit 1
}

# Convert SystemVerilog to Verilog
Write-Host ""
Write-Host "Converting SystemVerilog to Verilog..." -ForegroundColor Yellow

$sourceFiles = @(
    "src/pe/processing_element.sv",
    "src/array/systolic_array_4x4.sv", 
    "src/controller/tensor_controller.sv",
    "test/tensor_tb.sv"
)

$allSource = ($sourceFiles | ForEach-Object { Get-Content $_ -Raw }) -join "`n"
sv2v $sourceFiles -w build/tensor_all.v

if ($LASTEXITCODE -ne 0) {
    Write-Host "? sv2v conversion failed!" -ForegroundColor Red
    exit 1
}

# Add timescale
$content = Get-Content "build/tensor_all.v" -Raw
if (-not $content.StartsWith('`timescale')) {
    "`timescale 1ns/1ns`n" + $content | Set-Content "build/tensor_all.v" -NoNewline
}

Write-Host "? Conversion complete" -ForegroundColor Green

# Compile with Icarus Verilog
Write-Host ""
Write-Host "Compiling with Icarus Verilog..." -ForegroundColor Yellow

iverilog -o build/tensor_sim.vvp -g2012 build/tensor_all.v 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "? Compilation failed!" -ForegroundColor Red
    exit 1
}

Write-Host "? Compilation successful" -ForegroundColor Green
Write-Host ""
Write-Host "Build complete! Run with: vvp build/tensor_sim.vvp" -ForegroundColor Cyan
