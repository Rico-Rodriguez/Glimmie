from pathlib import Path

path = Path("project.yml")
text = path.read_text(encoding="utf-8")
extra = """
  SugarwingDeviceCheck:
    type: bundle.ui-testing
    platform: iOS
    sources: [../DeviceCheck/UITests]
    dependencies:
      - target: Sugarwing
    settings:
      base:
        GENERATE_INFOPLIST_FILE: YES
        PRODUCT_BUNDLE_IDENTIFIER: com.glimmie.sugarwing.uitests
        TEST_TARGET_NAME: Sugarwing
"""
if "SugarwingDeviceCheck" not in text:
    text = text.replace("schemes:", extra + "schemes:")
    text = text.replace(
        "      targets: [SugarwingTests]",
        "      targets: [SugarwingTests, SugarwingDeviceCheck]",
    )
    path.write_text(text, encoding="utf-8")
print(path.read_text(encoding="utf-8"))
