path = "lib/src/features/marketplace/auth/presentation/screens/role_selection_screen.dart"

with open(path, "r") as f:
    content = f.read()

old = "        case 'seller':\n          context.go('/seller');\n          break;"
new = "        case 'seller':\n          context.go('/onboarding/seller');\n          break;"

if new in content:
    print("Already fixed.")
elif old not in content:
    print("ERROR: exact match not found, printing context:")
    idx = content.find("case 'seller'")
    print(content[max(0,idx-20):idx+200])
else:
    content = content.replace(old, new)
    with open(path, "w") as f:
        f.write(content)
    print("Fixed: seller now routes to /onboarding/seller")
