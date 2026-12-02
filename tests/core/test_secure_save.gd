extends GutTest

func test_encrypt_decrypt_roundtrip():
	var data = {
		"health": 100,
		"position": {"x": 1.0, "y": 2.0, "z": 3.0},
		"inventory": ["item1", "item2"],
		"flags": {"test": true}
	}
	var encrypted = SecureSave.encrypt(data)
	assert_not_null(encrypted)
	assert_gt(encrypted.size(), 0)
	
	var decrypted = SecureSave.decrypt(encrypted)
	assert_not_null(decrypted)
	assert_eq(decrypted.health, 100)
	assert_eq(decrypted.position.x, 1.0)
	assert_eq(decrypted.inventory.size(), 2)
	assert_true(decrypted.flags.test)

func test_tampered_data_throws():
	var data = {"test": 1}
	var encrypted = SecureSave.encrypt(data)
	assert_not_null(encrypted)
	
	# Corrupt first byte
	encrypted[0] = encrypted[0] ^ 0xFF
	
	var decrypted = SecureSave.decrypt(encrypted)
	assert_null(decrypted)

func test_truncated_data_throws():
	var data = {"test": 1}
	var encrypted = SecureSave.encrypt(data)
	
	# Truncate to less than minimum size (salt + nonce + tag = 44 bytes)
	var truncated = encrypted.slice(0, 20)
	
	var decrypted = SecureSave.decrypt(truncated)
	assert_null(decrypted)

func test_wrong_passphrase_fails():
	var data = {"secret": "value"}
	var encrypted = SecureSave.encrypt(data, "correct_passphrase")
	
	var decrypted = SecureSave.decrypt(encrypted, "wrong_passphrase")
	assert_null(decrypted)
	
	var decrypted_correct = SecureSave.decrypt(encrypted, "correct_passphrase")
	assert_not_null(decrypted_correct)
	assert_eq(decrypted_correct.secret, "value")

func test_empty_data():
	var data = {}
	var encrypted = SecureSave.encrypt(data)
	var decrypted = SecureSave.decrypt(encrypted)
	assert_not_null(decrypted)
	assert_true(typeof(decrypted) == TYPE_DICTIONARY)

func test_complex_nested_data():
	var data = {
		"player": {
			"stats": {"health": 100, "stamina": 80},
			"position": {"x": 10.5, "y": 0.0, "z": -5.2}
		},
		"world": {
			"act": 3,
			"unlocked": [1, 2, 3]
		},
		"flags": {}
	}
	var encrypted = SecureSave.encrypt(data)
	var decrypted = SecureSave.decrypt(encrypted)
	
	assert_not_null(decrypted)
	assert_eq(decrypted.player.stats.health, 100)
	assert_eq(decrypted.player.position.x, 10.5)
	assert_eq(decrypted.world.act, 3)
	assert_eq(decrypted.world.unlocked.size(), 3)

func test_encrypt_to_file_and_decrypt():
	var data = {"file_test": true, "value": 42}
	var path = "user://test_save.sav"
	
	var err = SecureSave.encrypt_to_file(data, path)
	assert_eq(err, Error.OK)
	assert_true(FileAccess.file_exists(path))
	
	var decrypted = SecureSave.decrypt_from_file(path)
	assert_not_null(decrypted)
	assert_true(decrypted.file_test)
	assert_eq(decrypted.value, 42)
	
	# Cleanup
	DirAccess.remove_absolute(path)

func test_verify_integrity():
	var data = {"integrity": "test"}
	var path = "user://integrity_test.sav"
	
	SecureSave.encrypt_to_file(data, path)
	assert_true(SecureSave.verify_integrity(path))
	
	# Corrupt file
	var file = FileAccess.open(path, FileAccess.READ_WRITE)
	file.seek(10)
	file.store_8(file.get_8() ^ 0xFF)
	
	assert_false(SecureSave.verify_integrity(path))
	
	DirAccess.remove_absolute(path)