#pragma once
#include <array>

enum class Tonemapper : int
{
    Custom = 0,
    ACES = 1,
    AgX = 2,
    Neutral = 3
};

constexpr const char* TONEMAPPER_NAMES[] = { "Custom", "ACES", "AgX", "Khronos Neutral" };
constexpr int TONEMAPPER_COUNT = 4;

constexpr const char* SHAFT_QUALITY_NAMES[] = { "Low", "Medium", "High" };
constexpr int SHAFT_QUALITY_STEPS[] = { 16, 32, 64 };
constexpr int SHAFT_QUALITY_COUNT = 3;

struct RenderSettings
{
    float sunIntensity = 3.0f;
    float sunAzimuth = 0.0f;
    float sunElevation = 60.0f;
    float envIntensity = 1.0f;
    bool shadows = true;

    float exposure = 1.0f;
    bool bloom = true;
    float bloomStrength = 0.04f;
    int tonemapper = static_cast<int>(Tonemapper::Custom);

    bool ssao = true;
    float ssaoRadius = 0.5f;
    float ssaoIntensity = 1.0f;

    bool reflections = true;
    float reflectionStrength = 1.0f;
    float floorRoughness = 0.25f;

    bool ambientOcclusion = true;
    float ambientFloor = 0.02f;

    bool lightShafts = false;
    float shaftStrength = 1.0f;
    float shaftDensity = 0.05f;
    float shaftDirectionality = 0.3f;
    float shaftDistance = 40.0f;
    int shaftQuality = 1;
    std::array<float, 3> shaftTint{ 1.0f, 1.0f, 1.0f };

    bool operator==(const RenderSettings&) const = default;
};
