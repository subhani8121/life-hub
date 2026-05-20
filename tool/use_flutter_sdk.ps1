$flutterSdk = 'C:\flutter\flutter-sdk\bin'
$env:Path = "$flutterSdk;C:\Program Files\Git\cmd;$env:Path"
Write-Host "Using Flutter from: $flutterSdk"
flutter --version
