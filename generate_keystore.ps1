# PowerShell script to generate keystore for FlexiRyde Partner App
Write-Host "Generating keystore for FlexiRyde Partner App..." -ForegroundColor Green

# Create the keystore with predefined passwords
$keystorePath = "flexiryde_keystore.jks"
$keystorePassword = "FlexiRyde2024!"
$keyPassword = "FlexiRyde2024!"
$keyAlias = "flexiryde_key"

# Generate the keystore using keytool with non-interactive mode
$keytoolArgs = @(
    "-genkey",
    "-v",
    "-keystore", $keystorePath,
    "-keyalg", "RSA",
    "-keysize", "2048",
    "-validity", "10000",
    "-alias", $keyAlias,
    "-storepass", $keystorePassword,
    "-keypass", $keyPassword,
    "-dname", "CN=FlexiRyde Partner, OU=Mobile Development, O=FlexiRyde, L=Lagos, S=Lagos, C=NG"
)

try {
    & keytool @keytoolArgs
    
    if (Test-Path $keystorePath) {
        Write-Host "`n✅ Keystore generated successfully!" -ForegroundColor Green
        Write-Host "File: $keystorePath" -ForegroundColor Yellow
        Write-Host "Store Password: $keystorePassword" -ForegroundColor Yellow
        Write-Host "Key Password: $keyPassword" -ForegroundColor Yellow
        Write-Host "Key Alias: $keyAlias" -ForegroundColor Yellow
        Write-Host "`n⚠️  Please save these credentials securely!" -ForegroundColor Red
    } else {
        Write-Host "❌ Failed to generate keystore" -ForegroundColor Red
    }
} catch {
    Write-Host "❌ Error generating keystore: $_" -ForegroundColor Red
}

Write-Host "`nPress any key to continue..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown") 