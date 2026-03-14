@echo off
echo Generating keystore for FlexiRyde Partner App...
echo.

keytool -genkey -v -keystore flexiryde_keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias flexiryde_key -storepass flexiryde123456 -keypass flexiryde123456 -dname "CN=FlexiRyde Partner, OU=Mobile Development, O=FlexiRyde, L=Lagos, S=Lagos, C=NG"

echo.
echo Keystore generated successfully!
echo File: flexiryde_keystore.jks
echo Store Password: flexiryde123456
echo Key Password: flexiryde123456
echo Key Alias: flexiryde_key
echo.
echo Please save these credentials securely!
pause 