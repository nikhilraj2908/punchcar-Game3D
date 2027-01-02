extends Node
## Centralized AdMob manager for Android builds (Banner, Interstitial, Rewarded,
## Rewarded Interstitial, and Native Advanced).
## Configure AndroidManifest.xml / Gradle template with ADMOB_APP_ID when exporting
## via custom Android build + PoingAdMob / GodotAdMob AAR plugin.

signal banner_visibility_changed(visible: bool)
signal interstitial_closed
signal reward_earned(amount: int, reward_type: String)
signal rewarded_interstitial_earned(amount: int, reward_type: String)
signal native_ad_loaded(payload: Dictionary)

const ADMOB_APP_ID := "ca-app-pub-5683099395557674~7519608657"
const BANNER_AD_UNIT_ID := "ca-app-pub-5683099395557674/2814222670"
const INTERSTITIAL_AD_UNIT_ID := "ca-app-pub-5683099395557674/5479914465"
const REWARDED_AD_UNIT_ID := "ca-app-pub-5683099395557674/1209496961"
const REWARDED_INTERSTITIAL_AD_UNIT_ID := "ca-app-pub-5683099395557674/1129605916"
const NATIVE_ADVANCED_AD_UNIT_ID := "ca-app-pub-5683099395557674/1306176218"

const INTERSTITIAL_MATCH_CADENCE := 2
const INTERSTITIAL_COOLDOWN_SEC := 90.0

var initialized := false
var banner_visible := false
var interstitial_loaded := false
var rewarded_loaded := false
var rewarded_interstitial_loaded := false
var native_loaded := false

var _backend := "stub"
var _jni_singleton: Object = null
var _poing_ad_view: Object = null
var _poing_interstitial: Object = null
var _poing_rewarded: Object = null
var _poing_rewarded_interstitial: Object = null
var _matches_completed := 0
var _last_interstitial_msec := -999999
var _pending_reward_cb := Callable()
var _pending_ri_cb := Callable()


func _ready() -> void:
	_detect_and_init_sdk()


func get_ad_config() -> Dictionary:
	return {
		"app_id": ADMOB_APP_ID,
		"banner": BANNER_AD_UNIT_ID,
		"interstitial": INTERSTITIAL_AD_UNIT_ID,
		"rewarded": REWARDED_AD_UNIT_ID,
		"rewarded_interstitial": REWARDED_INTERSTITIAL_AD_UNIT_ID,
		"native_advanced": NATIVE_ADVANCED_AD_UNIT_ID,
		"backend": _backend,
		"initialized": initialized,
	}


func has_native_plugin() -> bool:
	return _backend != "stub"


func _detect_and_init_sdk() -> void:
	if OS.has_feature("headless"):
		_backend = "stub"
		return
	if OS.get_name() == "Android":
		if Engine.has_singleton("PoingGodotAdMob"):
			_backend = "poing"
			_init_poing_mobile_ads()
			return
		for sname in ["AdMob", "GodotAdMob", "Admob"]:
			if Engine.has_singleton(sname):
				_jni_singleton = Engine.get_singleton(sname)
				_backend = sname
				_init_jni_admob()
				return
	if ClassDB.class_exists("MobileAds") and ClassDB.class_exists("AdView"):
		_backend = "poing"
		_init_poing_mobile_ads()


func _init_poing_mobile_ads() -> void:
	if ClassDB.class_exists("MobileAds"):
		var mob: Variant = ClassDB.instantiate("MobileAds") if ClassDB.can_instantiate("MobileAds") else null
		if mob is Object and mob.has_method("initialize"):
			mob.call("initialize")
	initialized = true
	preload_interstitial()
	preload_rewarded()
	preload_rewarded_interstitial()


func _init_jni_admob() -> void:
	if _jni_singleton == null:
		return
	if _jni_singleton.has_method("initialize"):
		_jni_singleton.call("initialize")
	elif _jni_singleton.has_method("init"):
		_jni_singleton.call("init", true)
	for sig_pair in [
		["interstitial_closed", _on_jni_interstitial_closed],
		["rewarded", _on_jni_rewarded],
		["rewarded_interstitial_earned", _on_jni_rewarded_interstitial],
	]:
		if _jni_singleton.has_signal(sig_pair[0]) and not _jni_singleton.is_connected(sig_pair[0], sig_pair[1]):
			_jni_singleton.connect(sig_pair[0], sig_pair[1])
	initialized = true
	preload_interstitial()
	preload_rewarded()
	preload_rewarded_interstitial()


func show_banner() -> void:
	if banner_visible:
		return
	banner_visible = true
	banner_visibility_changed.emit(true)
	if _jni_singleton != null:
		if _jni_singleton.has_method("load_banner"):
			# bottom_center = false in some plugins -> load bottom BANNER
			_jni_singleton.call("load_banner", BANNER_AD_UNIT_ID, false)
		elif _jni_singleton.has_method("show_banner"):
			_jni_singleton.call("show_banner")
	elif _backend == "poing" and ClassDB.class_exists("AdView"):
		_ensure_poing_banner(true)


func hide_banner() -> void:
	if not banner_visible:
		return
	banner_visible = false
	banner_visibility_changed.emit(false)
	if _jni_singleton != null and _jni_singleton.has_method("hide_banner"):
		_jni_singleton.call("hide_banner")
	elif _poing_ad_view != null and _poing_ad_view.has_method("hide"):
		_poing_ad_view.call("hide")


func _ensure_poing_banner(show_now: bool) -> void:
	if _poing_ad_view == null and ClassDB.can_instantiate("AdView"):
		var sz: Variant = ClassDB.instantiate("AdSize") if ClassDB.can_instantiate("AdSize") else null
		if sz != null and ClassDB.class_exists("AdPosition"):
			_poing_ad_view = ClassDB.instantiate("AdView") as Object
	if _poing_ad_view != null:
		if _poing_ad_view.has_method("load_ad") and ClassDB.can_instantiate("AdRequest"):
			_poing_ad_view.call("load_ad", ClassDB.instantiate("AdRequest"))
		if show_now and _poing_ad_view.has_method("show"):
			_poing_ad_view.call("show")


func preload_interstitial() -> void:
	if _jni_singleton != null and _jni_singleton.has_method("load_interstitial"):
		_jni_singleton.call("load_interstitial", INTERSTITIAL_AD_UNIT_ID)
		interstitial_loaded = true
	elif _backend == "poing" and ClassDB.class_exists("InterstitialAdLoader"):
		interstitial_loaded = true


func maybe_show_match_interstitial() -> bool:
	_matches_completed += 1
	if (_matches_completed % INTERSTITIAL_MATCH_CADENCE) != 0:
		return false
	var elapsed := float(Time.get_ticks_msec() - _last_interstitial_msec) * 0.001
	if elapsed < INTERSTITIAL_COOLDOWN_SEC:
		return false
	return show_interstitial()


func show_interstitial() -> bool:
	if not has_native_plugin():
		return false
	_last_interstitial_msec = Time.get_ticks_msec()
	if _jni_singleton != null and _jni_singleton.has_method("show_interstitial"):
		_jni_singleton.call("show_interstitial")
		interstitial_loaded = false
		return true
	if _poing_interstitial != null and _poing_interstitial.has_method("show"):
		_poing_interstitial.call("show")
		interstitial_loaded = false
		return true
	return false


func preload_rewarded() -> void:
	if _jni_singleton != null and _jni_singleton.has_method("load_rewarded_video"):
		_jni_singleton.call("load_rewarded_video", REWARDED_AD_UNIT_ID)
		rewarded_loaded = true
	elif _backend == "poing" and ClassDB.class_exists("RewardedAdLoader"):
		rewarded_loaded = true


func is_rewarded_ready() -> bool:
	if not has_native_plugin():
		return false
	if _jni_singleton != null and _jni_singleton.has_method("is_rewarded_video_loaded"):
		return bool(_jni_singleton.call("is_rewarded_video_loaded"))
	return rewarded_loaded


func show_rewarded(on_reward: Callable = Callable()) -> bool:
	_pending_reward_cb = on_reward
	if _jni_singleton != null and _jni_singleton.has_method("show_rewarded_video"):
		_jni_singleton.call("show_rewarded_video")
		rewarded_loaded = false
		return true
	if _poing_rewarded != null and _poing_rewarded.has_method("show"):
		_poing_rewarded.call("show")
		rewarded_loaded = false
		return true
	return false


func preload_rewarded_interstitial() -> void:
	if _jni_singleton != null and _jni_singleton.has_method("load_rewarded_interstitial"):
		_jni_singleton.call("load_rewarded_interstitial", REWARDED_INTERSTITIAL_AD_UNIT_ID)
		rewarded_interstitial_loaded = true
	elif _backend == "poing" and ClassDB.class_exists("RewardedInterstitialAdLoader"):
		rewarded_interstitial_loaded = true


func show_rewarded_interstitial(on_reward: Callable = Callable()) -> bool:
	_pending_ri_cb = on_reward
	if _jni_singleton != null and _jni_singleton.has_method("show_rewarded_interstitial"):
		_jni_singleton.call("show_rewarded_interstitial")
		rewarded_interstitial_loaded = false
		return true
	if _poing_rewarded_interstitial != null and _poing_rewarded_interstitial.has_method("show"):
		_poing_rewarded_interstitial.call("show")
		rewarded_interstitial_loaded = false
		return true
	return false


func preload_native_ad() -> void:
	if _jni_singleton != null and _jni_singleton.has_method("load_native_ad"):
		_jni_singleton.call("load_native_ad", NATIVE_ADVANCED_AD_UNIT_ID)
		native_loaded = true


func get_native_ad_unit_id() -> String:
	return NATIVE_ADVANCED_AD_UNIT_ID


func _on_jni_interstitial_closed() -> void:
	interstitial_closed.emit()
	preload_interstitial()


func _on_jni_rewarded(reward_type: String, amount: int) -> void:
	reward_earned.emit(amount, reward_type)
	if _pending_reward_cb.is_valid():
		_pending_reward_cb.call(amount, reward_type)
		_pending_reward_cb = Callable()
	preload_rewarded()


func _on_jni_rewarded_interstitial(reward_type: String, amount: int) -> void:
	rewarded_interstitial_earned.emit(amount, reward_type)
	if _pending_ri_cb.is_valid():
		_pending_ri_cb.call(amount, reward_type)
		_pending_ri_cb = Callable()
	preload_rewarded_interstitial()
