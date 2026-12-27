<img src="assets/food-factory.png" align="right" width="124" alt="Arcadia Food Factory">

# Arcadia Food Factory

Keep your backpack stocked for raids. Choose food and potions, review missing ingredients by vendor and craft only what you need to reach your targets.

[Download the addon](https://github.com/libsman/ArcadiaFoodFactory/releases/latest) · [English video guide (MP4, 96 seconds)](https://github.com/libsman/ArcadiaFoodFactory/releases/download/v1.0.0/ArcadiaFoodFactory-Guide-EN.mp4) · [CurseForge](https://www.curseforge.com/chronicles-of-arcadia/addons/arcadia-food-factory)

## Installation

Extract the release ZIP into `Chronicles of Arcadia/interface/addons/`. Check that `ArcadiaFoodFactory/ArcadiaFoodFactory.toc` sits directly inside that folder. Restart the client and type `/aff` or click the minimap icon. No other addon is required.

## Your first refill

1. **My supplies** — Pick from 23 foods and potions. Set a target for each or use the profile default of 200. A target of zero pauses refills for that item.
2. **Storage** — Open a bank or house chest and review the stacks to collect. Even **Take needed stacks** transfers whole stacks.
3. **Shopping** — Check vendors, open the relevant shop and review the cost. Confirm each purchase separately.
4. **Crafting** — Open the listed material bags manually in your backpack. Stand near the required tools and select **Craft all**. The queue checks recipes and refines ingredients as needed. The last batch can produce a few extra items.
5. **Storage** — Return leftover ingredients to storage. Finished food and potions stay with you.

In **Settings**, copy a profile and assign it to a class combination. Each character keeps separate targets and favorites. The video uses German game footage with English instructions.

Use `/aff stop` to stop the queue. An action already sent to the game can still finish. Use `/aff reset` to restore window positions.

## Languages

English, German, Spanish, French, Polish, Russian, Turkish, Simplified Chinese, Traditional Chinese, Japanese and Korean.

## Development

Run `python -m pip install -r requirements-dev.txt`, then `python -m unittest discover -v` and `python tools/build_release.py`. Pushes run tests and build a ZIP. Publishing a GitHub release with the matching ZIP triggers the CurseForge workflow. It verifies the archive against the tag before uploading.

Independent community addon by Blackkid. Licensed under [GPLv3](LICENSE).
