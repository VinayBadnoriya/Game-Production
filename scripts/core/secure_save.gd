class_name SecureSave
extends RefCounted

static var _key_cache: Dictionary = {}

static func _derive_key(passphrase: String, salt: PackedByteArray) -> PackedByteArray:
	var pbkdf2 = PBKDF2HMACSHA256.new()
	pbkdf2.iterations = 100000
	pbkdf2.salt = salt
	pbkdf2.password = passphrase.to_utf8_buffer()
	return pbkdf2.derive_key(32)

static func _get_device_passphrase() -> String:
	var device_id = OS.get_unique_id()
	var base = "mythological_horror_%s" % [device_id]
	return base

static func encrypt(data: Variant, passphrase: String = "") -> PackedByteArray:
	var json_str = JSON.stringify(data)
	var plaintext = json_str.to_utf8_buffer()
	
	var salt = PackedByteArray()
	salt.resize(16)
	CSRandomGenerator.fill_bytes(salt)
	
	var key = _derive_key(passphrase if passphrase != "" else _get_device_passphrase(), salt)
	
	var nonce = PackedByteArray()
	nonce.resize(12)
	CSRandomGenerator.fill_bytes(nonce)
	
	var cipher = AES256GCM.new()
	cipher.key = key
	cipher.nonce = nonce
	
	var ciphertext = cipher.encrypt(plaintext)
	var tag = cipher.get_tag()
	
	var output = PackedByteArray()
	output.append_array(salt)
	output.append_array(nonce)
	output.append_array(ciphertext)
	output.append_array(tag)
	
	return output

static func decrypt(encrypted: PackedByteArray, passphrase: String = "") -> Variant:
	if encrypted.size() < 16 + 12 + 16:
		push_error("SecureSave: Invalid encrypted data size")
		return null
	
	var salt = encrypted.slice(0, 16)
	var nonce = encrypted.slice(16, 28)
	var ciphertext = encrypted.slice(28, encrypted.size() - 16)
	var tag = encrypted.slice(encrypted.size() - 16, encrypted.size())
	
	var key = _derive_key(passphrase if passphrase != "" else _get_device_passphrase(), salt)
	
	var cipher = AES256GCM.new()
	cipher.key = key
	cipher.nonce = nonce
	
	var plaintext = cipher.decrypt(ciphertext, tag)
	if plaintext.size() == 0:
		push_error("SecureSave: Decryption failed - authentication tag mismatch")
		return null
	
	var json_str = plaintext.get_string_from_utf8()
	var result = JSON.parse_string(json_str)
	if result.error != Error.OK:
		push_error("SecureSave: JSON parse failed: %s" % result.error)
		return null
	
	return result.value

static func encrypt_to_file(data: Variant, path: String, passphrase: String = "") -> Error:
	var encrypted = encrypt(data, passphrase)
	if encrypted.size() == 0:
		return Error.FAILED
	
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return Error.CANT_OPEN
	
	file.store_buffer(encrypted)
	return Error.OK

static func decrypt_from_file(path: String, passphrase: String = "") -> Variant:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("SecureSave: Cannot open file: %s" % path)
		return null
	
	var encrypted = file.get_buffer(file.get_length())
	return decrypt(encrypted, passphrase)

static func verify_integrity(path: String, passphrase: String = "") -> bool:
	var result = decrypt_from_file(path, passphrase)
	return result != null