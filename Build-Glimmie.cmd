@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
set "REPO=Rico-Rodriguez/Glimmie"
set "BRANCH=glimmie/ios-book"
set "REMOTE=https://github.com/%REPO%.git"
set "CURRENT="
set "SHA="
set "RUN="
for /f "delims=" %%B in ('git branch --show-current') do set "CURRENT=%%B"
if not "%CURRENT%"=="%BRANCH%" goto wrong
for /f %%S in ('git rev-parse --verify HEAD') do set "SHA=%%S"
if not defined SHA goto wrong
git diff --quiet || goto dirty
git diff --cached --quiet || goto dirty
echo Checking Glimmie %SHA% on %REPO% branch %BRANCH%.
echo This does not change main or publish a release.
rem GitHub and local Git may have made separate commits with identical trees.
git fetch --no-tags "%REMOTE%" "refs/heads/%BRANCH%"
if errorlevel 1 goto push
git diff --quiet HEAD FETCH_HEAD --
if errorlevel 1 goto push
for /f %%S in ('git rev-parse --verify FETCH_HEAD') do set "SHA=%%S"
goto monitor
:push
git push "%REMOTE%" "HEAD:refs/heads/%BRANCH%"
if errorlevel 1 goto fail
:monitor
where gh >nul 2>&1 || goto manual
gh auth status --hostname github.com >nul 2>&1 || goto manual
set /a tries=0
:discover
set /a tries+=1
for /f %%R in ('gh run list --repo %REPO% --branch %BRANCH% --commit %SHA% --event push --limit 1 --json databaseId --jq ".[0].databaseId // empty"') do set "RUN=%%R"
if defined RUN goto watch
if %tries% GEQ 20 goto manual
timeout /t 5 /nobreak >nul
goto discover
:watch
echo https://github.com/%REPO%/actions/runs/%RUN%
gh run watch %RUN% --repo %REPO% --interval 15 --exit-status
if errorlevel 1 goto failedrun
set "DEST=%~dp0build\ios-%RUN%"
if exist "%DEST%\Glimmie.ipa" goto finished
gh run download %RUN% --repo %REPO% --name Glimmie-ipa --dir "%DEST%"
if errorlevel 1 goto manual
:finished
if not exist "%DEST%\Glimmie.ipa" goto manual
echo Ready to sideload: "%DEST%\Glimmie.ipa"
start "" explorer.exe "%DEST%"
pause
exit /b 0
:manual
echo Open the branch build below and download Glimmie-ipa after the checks pass.
echo https://github.com/%REPO%/actions/workflows/build-ipa.yml?query=branch%%3Aglimmie%%2Fios-book
start "" "https://github.com/%REPO%/actions/workflows/build-ipa.yml?query=branch%%3Aglimmie%%2Fios-book"
pause
exit /b 0
:failedrun
echo The build or a check failed. See https://github.com/%REPO%/actions/runs/%RUN%
pause
exit /b 1
:dirty
echo Tracked changes need to be reviewed and committed before uploading.
pause
exit /b 1
:wrong
echo Run this file in the Glimmie checkout on the glimmie/ios-book branch.
pause
exit /b 1
:fail
echo Git could not push the branch. Check GitHub access and the message above.
pause
exit /b 1
