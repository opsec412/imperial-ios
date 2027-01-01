// Standoff 2 — class / method / field name table for v1.2.0 il2cpp
// All resolution is BY NAME at runtime, so no raw offsets live here.
// Update this table when the game renames symbols; everything else stays put.
#pragma once

// ---- Assembly images inside standoff ----
#define IMG_ASSEMBLY_CSHARP     "Assembly-CSharp.dll"
#define IMG_UNITY_ENGINE        "UnityEngine.CoreModule.dll"
#define IMG_UNITY_PHYSICS       "UnityEngine.PhysicsModule.dll"

// ---- Namespace / class table ----
// The following class names are what standoff's il2cpp tree exposes. If a
// patch renames them, edit here and rebuild — no other file changes.
#define NS_ROOT                 ""
#define NS_NETWORK              "Network"
#define NS_GAME                 "Game"
#define NS_WEAPONS              "Weapons"

// Core gameplay entities
#define CLS_PLAYER              "PlayerController"
#define CLS_LOCAL_PLAYER        "LocalPlayerController"
#define CLS_CAMERA              "CameraController"
#define CLS_WEAPON              "WeaponController"
#define CLS_WEAPON_BASE         "BaseWeapon"
#define CLS_BULLET              "Bullet"
#define CLS_RECOIL              "RecoilController"
#define CLS_SPREAD              "SpreadController"
#define CLS_HEALTH              "HealthController"
#define CLS_TEAM                "TeamController"
#define CLS_MATCH               "MatchController"
#define CLS_ENTITY_MANAGER      "EntityManager"

// Skin system — AxleBolt names
#define CLS_SKIN_MANAGER        "SkinManager"
#define CLS_WEAPON_SKIN         "WeaponSkin"
#define CLS_SKIN_APPLIER        "SkinApplier"
#define CLS_ITEM_INSTANCE       "ItemInstance"

// Unity built-ins (always stable)
#define CLS_UE_OBJECT           "Object"
#define CLS_UE_GAMEOBJECT       "GameObject"
#define CLS_UE_COMPONENT        "Component"
#define CLS_UE_TRANSFORM        "Transform"
#define CLS_UE_CAMERA           "Camera"
#define CLS_UE_VECTOR3          "Vector3"
#define CLS_UE_VECTOR2          "Vector2"
#define CLS_UE_QUATERNION       "Quaternion"
#define CLS_UE_PHYSICS          "Physics"

// ---- Method names per class ----
// PlayerController
#define M_PLAYER_UPDATE         "Update"
#define M_PLAYER_LATE_UPDATE    "LateUpdate"
#define M_PLAYER_GET_POS        "get_position"
#define M_PLAYER_GET_HEAD       "GetHeadPosition"
#define M_PLAYER_IS_DEAD        "get_IsDead"
#define M_PLAYER_IS_LOCAL       "get_IsLocal"
#define M_PLAYER_IS_ENEMY       "IsEnemy"
#define M_PLAYER_GET_TEAM       "get_Team"
#define M_PLAYER_GET_BONE       "GetBoneTransform"      // int bone -> Transform

// WeaponController
#define M_WEAPON_FIRE           "Fire"
#define M_WEAPON_TRY_FIRE       "TryFire"
#define M_WEAPON_GET_RECOIL     "GetRecoil"
#define M_WEAPON_GET_SPREAD     "GetSpread"
#define M_WEAPON_UPDATE         "Update"

// RecoilController / SpreadController
#define M_RECOIL_APPLY          "ApplyRecoil"
#define M_SPREAD_GET            "GetCurrentSpread"

// CameraController
#define M_CAMERA_GET_MAIN       "get_main"              // UnityEngine.Camera::get_main
#define M_CAMERA_WORLD2SCREEN   "WorldToScreenPoint"
#define M_CAMERA_GET_POS        "get_transform"

// Skin system
#define M_SKIN_APPLY            "ApplySkin"
#define M_SKIN_GET_ID           "get_SkinId"
#define M_SKIN_SET_ID           "set_SkinId"
#define M_SKIN_GET_BY_ID        "GetSkinById"
#define M_SKIN_MGR_INSTANCE     "get_Instance"

// ---- Field names ----
#define F_PLAYER_HEALTH         "_health"
#define F_PLAYER_TEAM           "_teamId"
#define F_PLAYER_POS            "_position"
#define F_WEAPON_OWNER          "_owner"
#define F_WEAPON_DATA           "_weaponData"
#define F_WEAPON_SKIN_ID        "_skinId"
#define F_ENTITY_LIST           "_players"              // List<PlayerController>

// ---- Bone indices (standard unity humanoid enum) ----
enum : int {
    BONE_HIPS = 0, BONE_SPINE = 1, BONE_CHEST = 2, BONE_UPPER_CHEST = 3,
    BONE_NECK = 4, BONE_HEAD = 5,
    BONE_LEFT_SHOULDER = 6, BONE_LEFT_ARM = 7, BONE_LEFT_ELBOW = 8, BONE_LEFT_HAND = 9,
    BONE_RIGHT_SHOULDER = 10, BONE_RIGHT_ARM = 11, BONE_RIGHT_ELBOW = 12, BONE_RIGHT_HAND = 13,
    BONE_LEFT_LEG = 14, BONE_LEFT_KNEE = 15, BONE_LEFT_FOOT = 16,
    BONE_RIGHT_LEG = 17, BONE_RIGHT_KNEE = 18, BONE_RIGHT_FOOT = 19,
};
