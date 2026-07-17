import re

path = "lib/src/features/marketplace/auth/data/repositories/auth_repository_impl.dart"

with open(path, "r") as f:
    content = f.read()

method_match = re.search(
    r"(Future<WeAfricaUser\?> signInWithGoogle\(\) async \{.*?\n  \})",
    content, re.DOTALL
)

if not method_match:
    print("ERROR: could not locate signInWithGoogle method at all. Printing context:")
    idx = content.find("signInWithGoogle")
    print(content[max(0,idx-20):idx+700])
else:
    method_body = method_match.group(1)
    if "updateUserProfile" in method_body:
        print("Already patched: signInWithGoogle already calls updateUserProfile.")
    else:
        insert_after = re.search(r"if \(fbUser == null\) return null;\n(\s*)", method_body)
        if not insert_after:
            print("ERROR: could not find insertion point inside signInWithGoogle. Method body was:")
            print(method_body)
        else:
            indent = insert_after.group(1)
            insertion = (
                f"{indent}await _firebaseDataSource.updateUserProfile(fbUser.uid, {{\n"
                f"{indent}  if (fbUser.email != null) 'email': fbUser.email,\n"
                f"{indent}  if (fbUser.displayName != null) 'display_name': fbUser.displayName,\n"
                f"{indent}  if (fbUser.photoURL != null) 'photo_url': fbUser.photoURL,\n"
                f"{indent}  if (fbUser.phoneNumber != null && fbUser.phoneNumber!.isNotEmpty)\n"
                f"{indent}    'phone_number': fbUser.phoneNumber,\n"
                f"{indent}  'updated_at': DateTime.now().toIso8601String(),\n"
                f"{indent}}});\n\n{indent}"
            )
            new_method_body = method_body[:insert_after.end()] + insertion + method_body[insert_after.end():]
            new_content = content[:method_match.start()] + new_method_body + content[method_match.end():]
            with open(path, "w") as f:
                f.write(new_content)
            print("Patched successfully:", path)
