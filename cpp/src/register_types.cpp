#include <godot_cpp/core/class_db.hpp>
#include "anim_lod.h"
#include "combat_core.h"
#include "foot_ik.h"
#include "hitbox_pool.h"
#include "deferred_reaper.h"
#include "hit_ledger.h"
#include "light_probe_grid.h"
#include "hit_stop.h"
#include "node_pool.h"
#include "player_combat.h"
#include "player_motor.h"
#include "teleport_dodge.h"

using namespace godot;

static void avalon_init_level(ModuleInitializationLevel p_level) {
	if (p_level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		ClassDB::register_class<avalon::CombatCore>();
		ClassDB::register_class<avalon::PlayerMotor>();
		ClassDB::register_class<avalon::PlayerCombat>();
		ClassDB::register_class<avalon::HitStop>();
		ClassDB::register_class<avalon::TeleportDodge>();
		ClassDB::register_class<avalon::NodePool>();
		ClassDB::register_class<avalon::DeferredReaper>();
		ClassDB::register_class<avalon::HitLedger>();
		ClassDB::register_class<avalon::LightProbeGrid>();
		ClassDB::register_class<avalon::HitboxPool>();
		ClassDB::register_class<avalon::AnimationLod>();
		ClassDB::register_class<avalon::FootIk>();
	}
}

extern "C" {
GDExtensionBool GDE_EXPORT avalon_init(GDExtensionInterfaceGetProcAddress p_get_proc, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_init) {
	GDExtensionBinding::InitObject init_obj(p_get_proc, p_library, r_init);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	init_obj.register_initializer(avalon_init_level);
	return init_obj.init();
}
}
