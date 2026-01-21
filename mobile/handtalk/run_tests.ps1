# 🚀 Run All Tests - Automated Script

Write-Host "🧪 HandTalk Automated Testing Suite" -ForegroundColor Cyan
Write-Host "=================================" -ForegroundColor Cyan
Write-Host ""

# Configuration
$ErrorActionPreference = "Continue"
$testResults = @()

# Function to run test and record result
function Run-Test {
    param (
        [string]$Name,
        [string]$Command
    )
    
    Write-Host "▶ Running: $Name" -ForegroundColor Yellow
    Write-Host "  Command: $Command" -ForegroundColor Gray
    
    $startTime = Get-Date
    Invoke-Expression $Command 2>&1 | Tee-Object -Variable output
    $duration = (Get-Date) - $startTime
    
    $result = @{
        Name = $Name
        Success = $LASTEXITCODE -eq 0
        Duration = $duration
        Output = $output
    }
    
    if ($result.Success) {
        Write-Host "  ✅ PASSED (${duration}s)" -ForegroundColor Green
    } else {
        Write-Host "  ❌ FAILED (${duration}s)" -ForegroundColor Red
    }
    
    Write-Host ""
    return $result
}

# 1. Check dependencies
Write-Host "📦 Checking dependencies..." -ForegroundColor Cyan
$testResults += Run-Test -Name "Dependencies" -Command "flutter pub get"

# 2. Analyze code
Write-Host "🔍 Analyzing code..." -ForegroundColor Cyan
$testResults += Run-Test -Name "Code Analysis" -Command "flutter analyze"

# 3. Run unit tests
Write-Host "🧪 Running unit tests..." -ForegroundColor Cyan
$testResults += Run-Test -Name "Unit Tests" -Command "flutter test test/services_test.dart"

# 4. Run widget tests  
Write-Host "🎨 Running widget tests..." -ForegroundColor Cyan
$testResults += Run-Test -Name "Widget Tests" -Command "flutter test test/widget_test.dart"

# 5. Run all tests with coverage
Write-Host "📊 Running all tests with coverage..." -ForegroundColor Cyan
$testResults += Run-Test -Name "All Tests (Coverage)" -Command "flutter test --coverage"

# 6. Check for available devices
Write-Host "📱 Checking available devices..." -ForegroundColor Cyan
flutter devices | Tee-Object -Variable devices

# 7. Run integration tests (if devices available)
if ($devices -match "device") {
    Write-Host "🔗 Running integration tests..." -ForegroundColor Cyan
    
    # Windows
    if ($devices -match "Windows") {
        $testResults += Run-Test -Name "Integration (Windows)" -Command "flutter test integration_test/app_test.dart -d windows"
    }
    
    # Android
    if ($devices -match "android") {
        $testResults += Run-Test -Name "Integration (Android)" -Command "flutter test integration_test/app_test.dart -d android"
    }
    
    # Chrome
    if ($devices -match "Chrome") {
        $testResults += Run-Test -Name "Integration (Web)" -Command "flutter test integration_test/app_test.dart -d chrome"
    }
} else {
    Write-Host "⚠ No devices found. Skipping integration tests." -ForegroundColor Yellow
}

# Summary
Write-Host ""
Write-Host "=================================" -ForegroundColor Cyan
Write-Host "📊 TEST SUMMARY" -ForegroundColor Cyan
Write-Host "=================================" -ForegroundColor Cyan

$passed = ($testResults | Where-Object { $_.Success }).Count
$failed = ($testResults | Where-Object { -not $_.Success }).Count
$total = $testResults.Count

foreach ($result in $testResults) {
    $status = if ($result.Success) { "✅ PASS" } else { "❌ FAIL" }
    $duration = "{0:N2}s" -f $result.Duration.TotalSeconds
    Write-Host "$status - $($result.Name) ($duration)"
}

Write-Host ""
Write-Host "Total: $total | Passed: $passed | Failed: $failed" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })

# Generate coverage report
if (Test-Path "coverage/lcov.info") {
    Write-Host ""
    Write-Host "📈 Coverage report generated:" -ForegroundColor Cyan
    Write-Host "   coverage/lcov.info" -ForegroundColor Gray
    
    # Optional: Generate HTML report (requires genhtml)
    if (Get-Command genhtml -ErrorAction SilentlyContinue) {
        genhtml coverage/lcov.info -o coverage/html
        Write-Host "   coverage/html/index.html" -ForegroundColor Gray
        Write-Host ""
        Write-Host "▶ Opening coverage report..." -ForegroundColor Yellow
        Start-Process "coverage/html/index.html"
    }
}

# Exit with appropriate code
if ($failed -gt 0) {
    Write-Host ""
    Write-Host "❌ Some tests failed. Please review the output above." -ForegroundColor Red
    exit 1
} else {
    Write-Host ""
    Write-Host "✅ All tests passed successfully!" -ForegroundColor Green
    exit 0
}
