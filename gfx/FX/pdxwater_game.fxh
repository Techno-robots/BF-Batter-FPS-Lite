Includes = {
	"cw/heightmap.fxh"
	"cw/utility.fxh"
	"cw/camera.fxh"
	"cw/shadow.fxh"
	"cw/random.fxh"
	"cw/pdxmesh_buffers.fxh"
	"jomini/jomini_fog.fxh"
	"jomini/jomini_lighting.fxh"
	"jomini/jomini_water.fxh"
	"jomini/jomini_water_default.fxh"
	"jomini/jomini_river.fxh"
	"jomini/jomini_fog_of_war.fxh"
	"dynamic_masks.fxh"
	"constants_game.fxh"
	"fog_of_war.fxh"
	"seasons.fxh"
	"seasons_ice.fxh"
}

PixelShader =
{

	Code
	[[
		// Shore
		#define WavesMaskLargeContrast -0.233
		#define WavesMaskLargePosition 0.609
		#define WavesInnerFadeContrast 0.25
		#define WavesInnerFadePosition 0.15
		#define WavesFlowFoamContrast 0.96
		#define WavesFlowFoamPosition 1.23

		#define FoamNoiseContrast 1.6
		#define FoamNoisePosition 1.4

		#define LargeNoiseContrast 0.75
		#define LargeNoisePosition 0.57
		#define LargeNoiseScale 0.01
		#define LargeNoiseSpeed 0.004

		#define ShoreMaskLargeContrast 	0.754
		#define ShoreMaskLargePosition 	0.266
		#define ShoreInnerFadeContrast 	0.102
		#define ShoreInnerFadePosition 	0.108
		#define ShoreFlowFoamContrast 0.39
		#define ShoreFlowFoamPosition 0.55

		#define CausticsMaskLargeContrast 3.246
		#define CausticsMaskLargePosition 2.754
		#define CausticsInnerFadeContrast 0.102
		#define CausticsInnerFadePosition 0.108

		// Ocean
		#define OceanWaveNoiseMin 0.1
		#define OceanWaveNoiseMax 1.0

		#define OceanWaveStrength 0.25
		#define OceanWaveMin 1.85
		#define OceanWaveMax 2.9

		#define OceanFadeMin -0.7
		#define OceanFadeMax 1.1

		#define OceanDistanceEnd		1050.0
		#define OceanWaveDistanceEnd	250.0
		#define OceanDistanceStart 		50.0

		#define OceanGlossModifier	 	0.75
		#define OceanSpecModifier 		15.0
		#define OceanFactorMultiplier	0.75

		// The zoomed-out fresnel pow offset can push the effective pow to zero or below at high
		// camera heights, which saturates the fresnel and turns all water into a cubemap mirror.
		#define WaterFresnelPowMin 		1.0

		#define CloudReflectionDistortion 	20.0
		#define CloudReflectionNoiseUv 		100.0
		#define CloudReflectionNormalDistortionMin 150.0
		#define CloudReflectionNormalDistortionMax 1000.0
		#define CloudReflectionStrength 0.05

		// Pond
		#define PondGlossScale 		0.5
		#define PondSpecular 		0.75

		#define PondNormalUvScale 	3.0
		#define PondNormalFlatten 	0.1
		#define PondWaveSpeed 		0.5

		#define PondDepthScale 		0.45
		#define PondDepthContrast 	1.25

		#define PondFoamScale 			8.0
		#define PondFoamDistortFactor 	0.1
		#define PondFoamSpeed			0.03
		#define PondCausticsStrength 	5.0

		// Ui Water
		#define UiWaterColor 			float3( 0.005, 0.012, 0.022 )
		#define UiWaterToSun 			float3( -0.5, 0.4, 0.8 )

		// Base normals
		#define UiWaterWaveSpeed 		1.5
		#define UiWaterWave1Scale 		float2( 0.5, 0.5 )
		#define UiWaterWave2Scale 		float2( 10.0, 3.0 )
		#define UiWaterWave3Scale 		float2( 6.0, 6.0 )
		#define UiWaterNormalUvScale 	0.075
		#define UiWaterNormalFlatten 	2.0

		// Flownormal (Main normal used at oceans)
		#define UiWaterFlowNormalUvScale 	0.3
		#define UiWaterFlowNormalBlend 		0.75
		#define UiWaterFlowNormalSpeed 		-0.05
		#define UiWaterFlowNormalFlatten	1.5

		// Specular Highlight
		#define UiWaterGlossScale 		0.9
		#define UiWaterSpecular 		0.05

		// Cubemap
		#define UiWaterWaterFresnelBias 0.01
		#define UiWaterFresnelPow 		4.00

		// Simulated movement
		#define UiWaterBoatSpeed 		2.55 	// Tried to match back particles speed
	]]

}


PixelShader =
{
	#//Same data that is being used in the river bottom shader
	TextureSampler BottomDiffuse
	{
		Ref = JominiRiver0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler BottomNormal
	{
		Ref = JominiRiver1
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler BottomProperties
	{
		Ref = JominiRiver2
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler EnvironmentMap
	{
		Ref = JominiEnvironmentMap
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		Type = "Cube"
	}

	struct SWaterMeshShaderData
	{
		float _ShipSpeed;
	};

	Code
	[[
		SWaterMeshShaderData GetWaterMeshShaderData( uint InstanceIndex )
		{
			SWaterMeshShaderData UserData;
			UserData._ShipSpeed = Data[ InstanceIndex + PDXMESH_USER_DATA_OFFSET + 0 ].x;

			return UserData;
		}

		float4 SampleNormalMapTextureAlpha( PdxTextureSampler2D Texture, float2 UV, float2 Scale, float Rotation, float Offset, float NormalFlatten )
		{
			float2 Rotate = float2( cos( Rotation ), sin( Rotation ) );

			float2 UVCoord = UV;
			UVCoord = float2( UVCoord.x * Rotate.x - UVCoord.y * Rotate.y, UVCoord.x * Rotate.y + UVCoord.y * Rotate.x );
			UVCoord *= Scale;
			UVCoord.y += Offset;

			float4 NormalSample =  PdxTex2DUpscaleNative( Texture, UVCoord );
			float3 Normal = UnpackNormal( NormalSample ).xzy;

			float2 InvRotate = float2( Rotate.x, -Rotate.y );
			Normal.xz = float2( Normal.x * InvRotate.x - Normal.z * InvRotate.y, Normal.x * InvRotate.y + Normal.z * InvRotate.x );
			Normal.z *= -1;

			Normal.y *= NormalFlatten;

			return float4( normalize( Normal ), NormalSample.a );
		}

		float LevelsScanP( float vInValue, float vPosition, float vRange )
		{
			return saturate( Levels( vInValue, vPosition - vRange, vPosition + vRange ) );
		}

		void AdjustOceanSpecular( inout SWaterLightingProperties lightingProperties, float OceanFactor )
		{
			float AdjustedGlossBase = lerp( lightingProperties._Glossiness, lightingProperties._Glossiness * OceanGlossModifier, OceanFactor );
			lightingProperties._Glossiness = AdjustedGlossBase;
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness( lightingProperties._Glossiness ) * _WaterGlossScale;

			lightingProperties._SpecularColor *= lerp( 1.0, OceanSpecModifier, OceanFactor );
		}

		float3 CalcFlowGame( PdxTextureSampler2D FlowMapTexture, PdxTextureSampler2D FlowNormalTexture, float2 FlowMapUV, float2 NormalMapUV, out float FoamMask )
		{
			float FlowMapScale = 5.0;
			float2 FlowCoordScale = _WaterFlowMapSize * FlowMapScale;
			float2 FlowCoord = FlowMapUV * FlowCoordScale;

			float2 BlendFactor = abs( 2.0 * frac( FlowCoord ) - 1.0 ) - 0.5;
			BlendFactor = 0.5 - 4.0 * BlendFactor * BlendFactor * BlendFactor;

			float2 NormalCoord = NormalMapUV * _WaterFlowNormalScale;
			float2 DDX = ddx( NormalCoord );
			float2 DDY = ddy( NormalCoord );

			float2 Offset = float2( 0.0, -_WaterFlowTime );

			float4 Sample1;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowCoord ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample1.xyz, Sample1.a );
			float4 Sample2;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowCoord + float2( 0.5, 0.0 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample2.xyz, Sample2.a );
			float4 Sample3;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowCoord + float2( 0.0, 0.5 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample3.xyz, Sample3.a );
			float4 Sample4;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowCoord + float2( 0.5, 0.5 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample4.xyz, Sample4.a );

			float4 Sample12 = lerp( Sample2, Sample1, BlendFactor.x );
			float4 Sample34 = lerp( Sample4, Sample3, BlendFactor.x );

			float4 Sample = lerp( Sample34, Sample12, BlendFactor.y );

			Sample.y *= _WaterFlowNormalFlatten;
			float3 Normal = normalize( Sample.xyz );

			FoamMask = Sample.a;
			return Normal;
		}

		float3 CalcUiFlowGame( PdxTextureSampler2D FlowMapTexture, PdxTextureSampler2D FlowNormalTexture, out float FoamMask, float3 WorldSpacePos, float ShipSpeed )
		{
			WorldSpacePos.z -= GlobalTime * UiWaterBoatSpeed * ShipSpeed;

			float FlowMapScale = 10.0;
			float2 FlowMapUv = WorldSpacePos.xz * 0.25;
			float2 FlowCoordScale = _WaterFlowMapSize * FlowMapScale;
			float2 FlowCoord = FlowMapUv * FlowCoordScale;

			float2 BlendFactor = abs( 2.0 * frac( FlowMapUv ) - 1.0 ) - 0.5;
			BlendFactor = 0.5 - 4.0 * BlendFactor * BlendFactor * BlendFactor;

			float2 NormalCoord = WorldSpacePos.xz * UiWaterFlowNormalUvScale;
			float2 DDX = ddx( NormalCoord );
			float2 DDY = ddy( NormalCoord );

			float2 Offset = float2( 0.0, -_WaterFlowTime );

			float4 Sample1;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowMapUv ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample1.xyz, Sample1.a );
			float4 Sample2;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowMapUv + float2( 0.5, 0.0 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample2.xyz, Sample2.a );
			float4 Sample3;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowMapUv + float2( 0.0, 0.5 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample3.xyz, Sample3.a );
			float4 Sample4;
			SampleFlowTexture( FlowMapTexture, FlowNormalTexture, floor( FlowMapUv + float2( 0.5, 0.5 ) ) / FlowCoordScale, NormalCoord, Offset, DDX, DDY, Sample4.xyz, Sample4.a );

			float4 Sample12 = lerp( Sample2, Sample1, BlendFactor.x );
			float4 Sample34 = lerp( Sample4, Sample3, BlendFactor.x );

			float4 Sample = lerp( Sample34, Sample12, BlendFactor.y );

			Sample.y *= UiWaterFlowNormalFlatten;
			float3 Normal = normalize( Sample.xyz );

			FoamMask = Sample.a;
			return Normal;
		}

		float GameCalcOceanWaves( float2 UV01, float2 WorldSpacePosXZ, float FlowFoamMask, float3 FlowNormal, float OceanFactor )
		{
			// Victoria 3 Ultimate Optimizer: early-out when smoothstep(0.5, 1.0, OceanFactor) == 0 (all shallow/coastal & zoomed-out water).
			float Strength = 400.0f * _WaterFoamStrength * smoothstep( 0.5, 1.0, OceanFactor );
			if ( Strength <= 0.0001f )
			{
				return 0.0;
			}

			// Noise
			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale * 8;
			float LargeNoise = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed * 4.0 ).r;
			float LargeNoise2 = PdxTex2D( FoamNoiseTexture, LargeNoiseUV * 0.5 + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed * 4.0 ).r;
			LargeNoise = LargeNoise * LargeNoise2;
			LargeNoise = smoothstep( OceanWaveNoiseMin, OceanWaveNoiseMax, LargeNoise ) * OceanWaveStrength;
			if ( LargeNoise <= 0.0001f )
			{
				return 0.0;
			}

			// Foamnoise under waves
			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * _WaterFoamScale + FlowNormal.xz * 0.1 ).rgb;

			// Wave Size/Contrast
			FlowFoamMask = LevelsScan( FlowFoamMask, OceanWaveMin, OceanWaveMax );
			float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( FlowFoamMask, 0.5 ) ).rgb;
			float OceanWavesFoam = saturate( dot( Foam, FoamRamp ) );

			// Waves
			OceanWavesFoam = Overlay( OceanWavesFoam, FlowFoamMask ) * LargeNoise * Strength;

			return OceanWavesFoam;
		}

		// Victoria 3 Ultimate Optimizer: combined coastal foam (Waves + Shore + Caustics) with depth early-outs
		// and hoisted shared FoamTexture + LargeNoise/LargeNoise2 samples (100% mathematically identical, skips up to 15 tex fetches on open ocean).
		float GameCalcCoastalFoamCombined( float2 WorldSpacePosXZ, float Depth, float FlowFoamMask, float3 FlowNormal )
		{
			float WavesMask = LevelsScanP( 1.0f - Depth, WavesMaskLargeContrast, WavesMaskLargePosition ) * LevelsScanP( Depth, WavesInnerFadeContrast, WavesInnerFadePosition );
			float ShoreMask = LevelsScanP( 1.0f - Depth, ShoreMaskLargeContrast, ShoreMaskLargePosition ) * LevelsScanP( Depth, ShoreInnerFadeContrast, ShoreInnerFadePosition );
			float CausticsMask = LevelsScanP( 1.0f - Depth, CausticsMaskLargeContrast, CausticsMaskLargePosition ) * LevelsScanP( Depth, CausticsInnerFadeContrast, CausticsInnerFadePosition );

			if ( WavesMask <= 0.0001f && ShoreMask <= 0.0001f && CausticsMask <= 0.0001f )
			{
				return 0.0;
			}

			// Shared texture lookups hoisted ONCE instead of 3x
			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * _WaterFoamScale + FlowNormal.xz * _WaterFoamDistortFactor ).rgb;

			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale;
			float LargeNoiseA = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float LargeNoiseB = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float SharedLargeNoise = LevelsScanP( Overlay( LargeNoiseB, LargeNoiseA ), LargeNoisePosition, LargeNoiseContrast );

			if ( SharedLargeNoise <= 0.0001f )
			{
				return 0.0;
			}

			float2 NoiseUV = WorldSpacePosXZ * _WaterFoamNoiseScale;
			float TotalFoam = 0.0;

			if ( WavesMask > 0.0001f )
			{
				float WavesFlow = LevelsScan( FlowFoamMask, WavesFlowFoamContrast, WavesFlowFoamPosition );
				float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( WavesMask * WavesFlow, 0.5 ) ).rgb;
				float FoamNoise1 = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed ).r;
				FoamNoise1 = LevelsScanP( FoamNoise1, FoamNoiseContrast, FoamNoisePosition );
				float FoamResult = saturate( dot( Foam, FoamRamp ) ) * WavesMask;
				TotalFoam += Overlay( FoamResult, WavesFlow ) * ( 50.0f * _WaterFoamStrength ) * FoamNoise1 * SharedLargeNoise;
			}

			if ( ShoreMask > 0.0001f )
			{
				float ShoreFlow = LevelsScan( FlowFoamMask, ShoreFlowFoamContrast, ShoreFlowFoamPosition );
				float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( ShoreMask * ShoreFlow, 0.5 ) ).rgb;
				float FoamNoise = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed ).r;
				FoamNoise = LevelsScanP( FoamNoise, FoamNoiseContrast, FoamNoisePosition );
				float FoamResult = dot( Foam, FoamRamp ) * ShoreMask;
				TotalFoam += saturate( Overlay( FoamResult, ShoreFlow ) * ( 50.0f * _WaterFoamStrength ) * FoamNoise * SharedLargeNoise );
			}

			if ( CausticsMask > 0.0001f )
			{
				float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( CausticsMask, 0.5 ) ).rgb;
				float FoamNoise = PdxTex2D( FoamNoiseTexture, NoiseUV * 0.5f + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed ).r;
				float FoamResult = dot( Foam, FoamRamp ) * CausticsMask;
				TotalFoam += saturate( FoamResult * ( 100.0f * _WaterFoamStrength ) * FoamNoise * SharedLargeNoise );
			}

			return TotalFoam;
		}

		float GameCalcFoamFactorWaves( float2 UV01, float2 WorldSpacePosXZ, float Depth, float FlowFoamMask, float3 FlowNormal )
		{
			float FoamMaskLarge = LevelsScanP( 1.0f - Depth, WavesMaskLargeContrast, WavesMaskLargePosition );

			float FoamMaskInnerRemove = LevelsScanP( Depth, WavesInnerFadeContrast, WavesInnerFadePosition );
			FoamMaskLarge *= FoamMaskInnerRemove;

			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * _WaterFoamScale + FlowNormal.xz * _WaterFoamDistortFactor ).rgb;

			FlowFoamMask = LevelsScan( FlowFoamMask, WavesFlowFoamContrast, WavesFlowFoamPosition );
			float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( FoamMaskLarge * FlowFoamMask, 0.5 ) ).rgb;

			// Break apart noise
			float2 NoiseUV = WorldSpacePosXZ * _WaterFoamNoiseScale;
			float FoamNoise1 = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed ).r;
			FoamNoise1 = LevelsScanP( FoamNoise1, FoamNoiseContrast, FoamNoisePosition );

			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale;
			float LargeNoise = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float LargeNoise2 = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			LargeNoise = Overlay( LargeNoise2, LargeNoise );
			LargeNoise = LevelsScanP( LargeNoise, LargeNoisePosition, LargeNoiseContrast );

			// Large waves
			float FoamResult = saturate( dot( Foam, FoamRamp ) ) * FoamMaskLarge;
			float Strength = 50.0f * _WaterFoamStrength;
			FoamResult = Overlay( FoamResult, FlowFoamMask ) * Strength * FoamNoise1 * LargeNoise;

			return FoamResult;
		}

		float GameCalcFoamFactorShore( float2 UV01, float2 WorldSpacePosXZ, float Depth, float FlowFoamMask, float3 FlowNormal )
		{
			// Foam calculation
			float FoamMaskLarge = LevelsScanP( 1.0f - Depth, ShoreMaskLargeContrast, ShoreMaskLargePosition );

			float FoamMaskInnerRemove = LevelsScanP( Depth, ShoreInnerFadeContrast, ShoreInnerFadePosition );
			FoamMaskLarge *= FoamMaskInnerRemove;

			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * _WaterFoamScale + FlowNormal.xz * _WaterFoamDistortFactor ).rgb;

			FlowFoamMask = LevelsScan( FlowFoamMask, ShoreFlowFoamContrast, ShoreFlowFoamPosition );
			float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( FoamMaskLarge * FlowFoamMask, 0.5 ) ).rgb;

			// Break apart noise
			float2 NoiseUV = WorldSpacePosXZ * _WaterFoamNoiseScale;
			float FoamNoise = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed  ).r;
			FoamNoise = LevelsScanP( FoamNoise, FoamNoiseContrast, FoamNoisePosition );

			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale;
			float LargeNoise = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float LargeNoise2 = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			LargeNoise = Overlay( LargeNoise2, LargeNoise );
			LargeNoise = LevelsScanP( LargeNoise, LargeNoisePosition, LargeNoiseContrast );

			// Large waves
			float FoamResult = dot( Foam, FoamRamp ) * FoamMaskLarge;
			float Strength = 50.0f * _WaterFoamStrength;
			FoamResult = Overlay( FoamResult, FlowFoamMask ) * Strength * FoamNoise * LargeNoise;

			return saturate( FoamResult );
		}

		float GameCalcFoamFactorCaustics( float2 UV01, float2 WorldSpacePosXZ, float Depth, float FlowFoamMask, float3 FlowNormal )
		{
			// Foam calculation
			float FoamMaskLarge = LevelsScanP( 1.0f - Depth, CausticsMaskLargeContrast, CausticsMaskLargePosition );

			float FoamMaskInnerRemove = LevelsScanP( Depth, CausticsInnerFadeContrast, CausticsInnerFadePosition );
			FoamMaskLarge *= FoamMaskInnerRemove;

			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * _WaterFoamScale + FlowNormal.xz * _WaterFoamDistortFactor ).rgb;

			float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( FoamMaskLarge, 0.5 ) ).rgb;

			// Break apart noise
			float2 NoiseUV = WorldSpacePosXZ * _WaterFoamNoiseScale * 0.5f;
			float FoamNoise = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * _WaterFoamNoiseSpeed  ).r;

			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale;
			float LargeNoise = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float LargeNoise2 = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			LargeNoise = Overlay( LargeNoise2, LargeNoise );
			LargeNoise = LevelsScanP( LargeNoise, LargeNoisePosition, LargeNoiseContrast );

			// Large waves
			float FoamResult = dot( Foam, FoamRamp ) * FoamMaskLarge;
			float Strength = 100.0f * _WaterFoamStrength;
			FoamResult = FoamResult * Strength * FoamNoise * LargeNoise;

			return saturate( FoamResult );
		}

		float GameCalcPondFoam( float2 UV01, float2 WorldSpacePosXZ, float Depth, float FlowFoamMask, float3 FlowNormal )
		{
			// Foam calculation
			float FoamMaskLarge = LevelsScanP( 1.0f - Depth, CausticsMaskLargeContrast, CausticsMaskLargePosition );

			float FoamMaskInnerRemove = LevelsScanP( Depth, CausticsInnerFadeContrast, CausticsInnerFadePosition );
			FoamMaskLarge *= FoamMaskInnerRemove;

			float3 Foam = PdxTex2D( FoamTexture, WorldSpacePosXZ * PondFoamScale + FlowNormal.xz * PondFoamDistortFactor ).rgb;

			float3 FoamRamp = PdxTex2DLod0( FoamRampTexture, float2( FoamMaskLarge, 0.5 ) ).rgb;

			// Break apart noise
			float2 NoiseUV = WorldSpacePosXZ;
			float FoamNoise = PdxTex2D( FoamNoiseTexture, NoiseUV + float2( 1.0f, 1.0f ) * JOMINIWATER_GlobalTime * PondFoamSpeed  ).r;

			float2 LargeNoiseUV = WorldSpacePosXZ * LargeNoiseScale;
			float LargeNoise = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( 1.0f, -1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			float LargeNoise2 = PdxTex2D( FoamNoiseTexture, LargeNoiseUV + float2( -1.0f, 1.0f ) * JOMINIWATER_GlobalTime * LargeNoiseSpeed ).r;
			LargeNoise = Overlay( LargeNoise2, LargeNoise );
			LargeNoise = LevelsScanP( LargeNoise, LargeNoisePosition, LargeNoiseContrast );

			// Large waves
			float FoamResult = dot( Foam, FoamRamp ) * FoamMaskLarge;
			float Strength = 100.0f * _WaterFoamStrength * PondCausticsStrength;
			FoamResult = FoamResult * Strength * FoamNoise * LargeNoise;

			return saturate( FoamResult );
		}

		float3 GameCalcRefraction( float3 WorldSpacePos, float3 Normal, float2 ScreenPos, float3 WaterColor, float Depth )
		{
			float3 WaterColorMap = lerp( WaterColor, _WaterColorMapTint, _WaterColorMapTintFactor ) * _NightWaterAdjustment;

			#if defined( JOMINI_REFRACTION_ENABLED )
				float4 RefractionSample = PdxTex2DLod0( RefractionTexture, ScreenPos / _ScreenResolution );
				float3 RefractionWorldSpacePos = DecompressWorldSpace( WorldSpacePos, RefractionSample.a );
				float RefractionDepth = WorldSpacePos.y - RefractionWorldSpacePos.y;
				Depth = min( Depth, RefractionDepth );

				float RefractionShoreMask = 1.0 - saturate( ( _WaterRefractionShoreMaskDepth - Depth ) * _WaterRefractionShoreMaskSharpness );

				float2 RefractionOffset = mul( ViewMatrix, float4( Normal.x, 0, Normal.z, 0 ) ).xy * float2(-1, 1);
				RefractionOffset *= _WaterRefractionScale * RefractionShoreMask * _WaterRefractionFade;

				float4 OffsetRefractionSample = PdxTex2DLod0( RefractionTexture, ( ScreenPos + RefractionOffset ) / _ScreenResolution );
				float3 OffsetRefractionWorldSpacePos = DecompressWorldSpace( WorldSpacePos, OffsetRefractionSample.a );

				float OffsetStep = step( WorldSpacePos.y, OffsetRefractionWorldSpacePos.y );
				RefractionSample = lerp( OffsetRefractionSample, RefractionSample, OffsetStep );
				RefractionWorldSpacePos = lerp( OffsetRefractionWorldSpacePos, RefractionWorldSpacePos, OffsetStep );
				RefractionDepth = WorldSpacePos.y - RefractionWorldSpacePos.y;

				float2 RefractionWaterColorUV = float2( RefractionWorldSpacePos.x / JOMINIWATER_MapSize.x, 1.0 - RefractionWorldSpacePos.z / JOMINIWATER_MapSize.y );
				float3 RefractionWaterColorMap = PdxTex2D( WaterColorTexture, RefractionWaterColorUV ).rgb * _NightWaterAdjustment;
				RefractionWaterColorMap = lerp( RefractionWaterColorMap, _WaterColorMapTint, _WaterColorMapTintFactor );
				ApplyDevastationWater( RefractionWaterColorMap, WorldSpacePos.xz );
				ApplyDevastationShore( RefractionSample.rgb, WorldSpacePos.xz );

				#if defined( CANAL )
					float HeightDiff = _WaterHeight - GetHeight( WorldSpacePos.xz );
					float CanalDepth = min( pow( 1.0 - HeightDiff, WATER_CANAL_DEPTH_AMP ), WATER_CANAL_DEPTH_MAX );
					float3 Refraction = CalcTerrainUnderwaterSeeThrough( CanalDepth, RefractionWorldSpacePos, RefractionWaterColorMap, RefractionSample.rgb );
				#else
					float3 Refraction = CalcTerrainUnderwaterSeeThrough( RefractionDepth, RefractionWorldSpacePos, RefractionWaterColorMap, RefractionSample.rgb );
				#endif

				#if !defined( RIVER )
					Refraction = lerp( WaterColorMap, Refraction, pow( 1.0 - _WaterZoomedInZoomedOutFactor, 2.0 ) );
				#endif
			#else
				float3 Refraction = WaterColorMap;
			#endif

			return Refraction;
		}

		// The ice is a terrain detail material with its height in the diffuse alpha; the snow height-blends onto it the way the terrain lays snow, and the blended normal rides the lip's base normal as detail.
		float3 GameCalcIce( in SWaterParameters Input, float3 BaseNormal, float SnowCoverage, float WaterFade )
		{
			float2 IceUV = CalcDetailUV( Input._WorldSpacePos.xz ) * _SeasonIceTextureScale;
			float4 Diffuse = PdxTex2D( DetailTextures, float3( IceUV, _SeasonIceTextureIndex ) );
			float3 Normal = UnpackRRxGNormal( PdxTex2D( NormalTextures, float3( IceUV, _SeasonIceTextureIndex ) ) ).xyz;
			float4 Properties = PdxTex2D( MaterialTextures, float3( IceUV, _SeasonIceTextureIndex ) );

			if ( SnowCoverage > 0.0 )
			{
				float2 SnowUV = CalcDetailUV( Input._WorldSpacePos.xz );
				float4 SnowDiffuse = PdxTex2D( DetailTextures, float3( SnowUV, _SeasonIceSnowTextureIndex ) );
				float3 SnowNormal = UnpackRRxGNormal( PdxTex2D( NormalTextures, float3( SnowUV, _SeasonIceSnowTextureIndex ) ) ).xyz;
				float4 SnowProperties = PdxTex2D( MaterialTextures, float3( SnowUV, _SeasonIceSnowTextureIndex ) );

				float IceHeight = lerp( 0.0, Diffuse.a, 1.0 - _SeasonIceSnowTextureWeight );
				float SnowHeight = lerp( 1.0, SnowDiffuse.a, _SeasonIceSnowTextureWeight );
				float2 BlendFactors = CalcHeightBlendFactors( float2( IceHeight, SnowHeight ), float2( 1.0 - SnowCoverage, SnowCoverage ), _DetailBlendRange * _SeasonIceSnowBlendContrast );
				Diffuse.rgb = lerp( Diffuse.rgb, SnowDiffuse.rgb, BlendFactors.y );
				Normal = lerp( Normal, SnowNormal, BlendFactors.y );
				Properties = lerp( Properties, SnowProperties, BlendFactors.y );
			}

			Normal = normalize( lerp( Normal, float3( 0.0, 0.0, 1.0 ), _SeasonIceNormalFlatten ) );

			// The swizzles convert between the world's y-up and the blend's z-up.
			float3 WorldNormal = ReorientNormal( BaseNormal.xzy, Normal ).xzy;

			// The same zoomed-out gloss rolloff every lit map surface runs, or the sheet keeps its full sun blob after the land around it has dulled.
			Properties.a = ScaleRoughnessByDistance( Properties.a, Input._WorldSpacePos );
			SMaterialProperties MaterialProps = GetMaterialProperties( Diffuse.rgb, WorldNormal, Properties.a, Properties.g, Properties.b );
			// The water pass shadows its composited output, so the sun light here stays unshadowed
			SLightingProperties LightingProps = GetSunLightingProperties( Input._WorldSpacePos, 1.0 );
			float3 FrozenColor = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );

			return FrozenColor * WaterFade;
		}

		float4 GameCalcWater( in SWaterParameters Input )
		{
			float3 ToCamera = CameraPosition.xyz - Input._WorldSpacePos;
			float3 ToCameraDir = normalize( ToCamera );

			// Calc Depth
			float Depth = Input._Depth;
			#if ( defined( RIVER ) ) && defined( JOMINI_REFRACTION_ENABLED )
				float4 RefractionSample = PdxTex2DLod0( RefractionTexture, Input._ScreenSpacePos.xy / _ScreenResolution );
				float3 RefractionWorldSpacePos = DecompressWorldSpace( Input._WorldSpacePos, RefractionSample.a );
				float RefractionDepth = Input._WorldSpacePos.y - RefractionWorldSpacePos.y;
				Depth = min( Depth, RefractionDepth );
				float WaterFade = 1.0f - saturate( (_WaterFoamShoreMaskDepth - Depth) * _WaterFoamShoreMaskSharpness ) ;
			#else
				float WaterFade = 1.0f - saturate( (_WaterFadeShoreMaskDepth - Depth) * _WaterFadeShoreMaskSharpness ) ;
			#endif

			// A frozen copy composited over the live water; the coverage comes first, and a solid sheet skips the whole water stack below.
			bool WaterVisible = true;
			#if !defined( RIVER ) && !defined( CANAL ) && !defined( LOW_QUALITY_SHADERS )
				float2 IceMapCoords = Input._WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
				float IceCoverage;
				float IceSnowCoverage;
				float IceFieldValue;
				float IcePlateNoise;
				SSeasonColdField IceField;
				SSeasonColdField IceSnowField;
				SeasonCalcIceCoverage( IceMapCoords, IceCoverage, IceSnowCoverage, IceFieldValue, IcePlateNoise, IceField, IceSnowField );

				// Debug: one coverage stage as greyscale; the edge line toggle overlays the final freeze line so every stage reads against the real edge. The lip normal view falls through to the lip computation instead.
				if ( _SeasonIceDebugView > 0.5 && _SeasonIceDebugView < 3.5 )
				{
					float DebugValue = _SeasonIceDebugView > 2.5 ? IceCoverage : IceFieldValue;
					float3 DebugColor = vec3( DebugValue );
					if ( _SeasonIceDebugEdgeLine > 0.5 )
					{
						DebugColor = lerp( DebugColor, float3( 1.0, 0.0, 0.0 ), SeasonDebugContourStripe( IceCoverage ) );
					}
					return float4( DebugColor, WaterFade );
				}

				// Taken before any divergent branch: derivatives inside divergent flow are undefined.
				float IceFootprintUV = max( length( ddx( IceMapCoords ) ), length( ddy( IceMapCoords ) ) );

				// The edge is a hard cut on the freeze line.
				float EdgeAlpha = IceCoverage >= 0.5 ? 1.0 : 0.0;
				float IceMask = EdgeAlpha * _SeasonsStrength;

				// Open water has no lip; the flat-normal colour keeps the view an even ground the rim tilts stand out against.
				if ( _SeasonIceDebugView > 3.5 && IceMask <= 0.0 )
				{
					return float4( float3( 0.25, 0.25, 1.0 ), WaterFade );
				}

				WaterVisible = IceMask < 1.0;
			#endif

			float3 FinalColor = vec3( 0.0f );
			if ( WaterVisible )
			{
				float4 WaterColorAndSpec = PdxTex2D( WaterColorTexture, Input._WorldUV );
				float GlossMap = WaterColorAndSpec.a;

				// Ocean fade
				float FadeStart = OceanDistanceEnd - OceanDistanceStart;
				float DistanceBlend = FadeStart - CameraPosition.y + OceanDistanceStart;
				DistanceBlend = RemapClamped( DistanceBlend, 0.0, FadeStart, 0.0, 1.0 );

				// OceanWave fade
				FadeStart = OceanWaveDistanceEnd - OceanDistanceStart;
				float WaveDistanceBlend = FadeStart - CameraPosition.y + OceanDistanceStart;
				WaveDistanceBlend = RemapClamped( WaveDistanceBlend, 0.0, FadeStart, 0.0, 0.75 );

				float OceanMap = PdxTex2D( FoamMapTexture, Input._WorldUV ).r;
				float OceanFactor = smoothstep( OceanFadeMin, OceanFadeMax, OceanMap ) * DistanceBlend * OceanFactorMultiplier;

				// Normals
				float2 UVCoord = Input._WorldSpacePos.xz * float2( 1.0, -1.0 ) * Input._NoiseScale;
				float3 NormalMap1 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave1Scale, _WaterWave1Rotation, JOMINIWATER_GlobalTime * _WaterWave1Speed * Input._WaveSpeedScale, _WaterWave1NormalFlatten * Input._WaveNoiseFlattenMult );
				float3 NormalMap2 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave2Scale, _WaterWave2Rotation, JOMINIWATER_GlobalTime * _WaterWave2Speed * Input._WaveSpeedScale, _WaterWave2NormalFlatten * Input._WaveNoiseFlattenMult );
				float3 NormalMap3 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave3Scale, _WaterWave3Rotation, JOMINIWATER_GlobalTime * _WaterWave3Speed * Input._WaveSpeedScale, _WaterWave3NormalFlatten * Input._WaveNoiseFlattenMult );
				float3 Normal = NormalMap1 + NormalMap2 + NormalMap3;

				// Ocean Flow Normal
				Normal = lerp( Normal, Input._FlowNormal, OceanFactor * WaveDistanceBlend );

				// Calculate rotated normal
				#ifdef WATER_LOCAL_SPACE_NORMALS
					float3x3 TBN = Create3x3( Input._Tangent, Input._Bitangent, Input._Normal );
					Normal = normalize( mul( Normal.xzy, TBN ) );
				#else
					Normal = normalize( Normal );
				#endif

				// Refraction
				float3 Refraction = GameCalcRefraction( Input._WorldSpacePos, Normal, Input._ScreenSpacePos.xy, WaterColorAndSpec.rgb, Input._Depth );

				// Foam (hoisted & depth-guarded lossless calculation)
				float FoamFactor = GameCalcCoastalFoamCombined( Input._WorldSpacePos.xz, Input._Depth, Input._FlowFoamMask, Input._FlowNormal );
				FoamFactor += GameCalcOceanWaves( Input._WorldUV, Input._WorldSpacePos.xz, Input._FlowFoamMask, Input._FlowNormal, OceanFactor );

				// Prelight color
				float Facing = 1.0f - max( dot( Normal, ToCameraDir ), 0.0f );
				float3 WaterDiffuse = lerp( _WaterColorDeep, _WaterColorShallow, Facing );
				WaterDiffuse *= _WaterDiffuseMultiplier;

				// Light
				SWaterLightingProperties lightingProperties;
				lightingProperties._WorldSpacePos = Input._WorldSpacePos;
				lightingProperties._ToCameraDir = ToCameraDir;
				lightingProperties._Normal = Normal;
				lightingProperties._Diffuse = WaterDiffuse + FoamFactor;
				lightingProperties._Glossiness = lerp( _WaterGlossBase, GlossMap, _WaterZoomedInZoomedOutFactor );
				lightingProperties._SpecularColor = vec3( _WaterSpecular );
				lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness( lightingProperties._Glossiness ) * _WaterGlossScale;

				// Victoria 3 Ultimate Optimizer: decorative cloud reflections on water removed (clouds disabled).

				// Ocean gloss
				AdjustOceanSpecular( lightingProperties, OceanFactor );

				// Ocean specular
				float3 DiffuseLight = vec3( 0.0f );
				float3 SpecularLight = vec3( 0.0f );
				CalculateSunLight( lightingProperties, 1.0f, _WaterToSunDir, DiffuseLight, SpecularLight );
				FinalColor = ComposeLight( lightingProperties, 1.0f, _WaterToSunDir, DiffuseLight, SpecularLight * _WaterSpecularFactor );

				FinalColor *= WaterFade;

				// Cubemap reflection
				float3 Reflection = CalcReflection( Normal, ToCameraDir ) * _NightWaterAdjustment;
				float FresnelFactor = Fresnel( abs( dot( lightingProperties._ToCameraDir, Normal ) ), _WaterFresnelBias, max( _WaterFresnelPow, WaterFresnelPowMin ) ) * WaterFade;
				FinalColor += lerp( Refraction, Reflection, FresnelFactor );
			}

			#if !defined( RIVER ) && !defined( CANAL ) && !defined( LOW_QUALITY_SHADERS )
				if ( IceMask > 0.0 )
				{
					// The band lives in coverage, so the rim exists only where the ice thins toward the freeze point; the saturated sheet stays flat.
					float LipLineWidth = max( _SeasonIceLipLineWidth, 0.0001 );
					float LipWallWidth = max( _SeasonIceLipWidth, 0.0001 );
					// Wall proximity on its own 0..1 scale, so the two width knobs stay independent: line width owns smooth stretches, wall width owns plate slopes.
					float LipWallClimb = 1.0 - abs( IcePlateNoise * 2.0 - 1.0 );
					float LipWidth = lerp( LipLineWidth, LipWallWidth, _SeasonIceDepthNoise > 0.0 ? LipWallClimb : 0.0 );
					// Full tilt at the cut, tapering only inward: easing the tilt back toward the edge leaves a flat-lit strip along the waterline that reads as a border highlight.
					float Rim = 1.0 - smoothstep( 0.5, 0.5 + LipWidth, IceCoverage );
					// Contrast below one widens the crest plateau instead of raising a plain pow: that has an unbounded slope at zero and cuts a hard line along the band's inner contour.
					float LipProfile = _SeasonIceLipContrast >= 1.0 ? pow( Rim, _SeasonIceLipContrast ) : 1.0 - pow( 1.0 - Rim, 1.0 / max( _SeasonIceLipContrast, 0.25 ) );

					// The tilt fades as the plate cells shaping the edge fall toward a few pixels on screen, where their rims turn into per-pixel sparkle.
					float PlateCellPixels = 1.0 / max( SeasonNoiseTiles( _SeasonIceNoiseScale ) * SEASONS_MAP_ASPECT * IceFootprintUV, 0.0001 );
					float LipResolve = saturate( PlateCellPixels / 8.0 );
					float LipTilt = LipProfile * _SeasonIceLipStrength * LipResolve;

					// Probes the full coverage at world-space offsets so each floe's rim tilts outward from its own wall.
					float2 OutwardDirection = float2( 0.0, 0.0 );
					if ( LipTilt > 0.0 )
					{
						OutwardDirection = SeasonCalcIceLipOutward( Input._WorldSpacePos, IceField, IceSnowField, IceFootprintUV, IcePlateNoise * 2.0 - 1.0 );
					}
					float3 IceBaseNormal = normalize( float3( OutwardDirection.x * LipTilt, 1.0, OutwardDirection.y * LipTilt ) );

					// Debug: the lip's base normal in normal-map colours, up in blue; squared to counter the display transform, which otherwise washes the tilts into an even teal.
					if ( _SeasonIceDebugView > 3.5 )
					{
						float3 DebugNormal = IceBaseNormal.xzy * 0.5 + 0.5;
						return float4( DebugNormal * DebugNormal, WaterFade );
					}

					float3 IceColor = GameCalcIce( Input, IceBaseNormal, IceSnowCoverage, WaterFade );
					FinalColor = lerp( FinalColor, IceColor, IceMask );
				}
			#endif

			// Fade
			#ifdef JOMINIWATER_BORDER_LERP
				float ExtraFade = 1.0f - ( Input._WorldUV.x - 1.0f ) / JOMINIWATER_BorderLerpSize;
				WaterFade *= ExtraFade;
			#endif

			return float4( FinalColor, WaterFade );
		}

		float4 GameCalcWaterPond( in SWaterParameters Input )
		{
			float4 WaterColorAndSpec = PdxTex2D( WaterColorTexture, Input._WorldUV );
			float GlossMap = WaterColorAndSpec.a;

			float3 ToCamera = CameraPosition.xyz - Input._WorldSpacePos;
			float3 ToCameraDir = normalize( ToCamera );

			// Normals
			float2 UVCoord = Input._WorldSpacePos.xz * float2( 1.0, -1.0 ) * Input._NoiseScale * PondNormalUvScale;
			float3 NormalMap1 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave1Scale, _WaterWave1Rotation, JOMINIWATER_GlobalTime * _WaterWave1Speed * Input._WaveSpeedScale * PondWaveSpeed, _WaterWave1NormalFlatten * Input._WaveNoiseFlattenMult * PondNormalFlatten );
			float3 NormalMap2 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave2Scale, _WaterWave2Rotation, JOMINIWATER_GlobalTime * _WaterWave2Speed * Input._WaveSpeedScale * PondWaveSpeed, _WaterWave2NormalFlatten * Input._WaveNoiseFlattenMult * PondNormalFlatten );
			float3 NormalMap3 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, _WaterWave3Scale, _WaterWave3Rotation, JOMINIWATER_GlobalTime * _WaterWave3Speed * Input._WaveSpeedScale * PondWaveSpeed, _WaterWave3NormalFlatten * Input._WaveNoiseFlattenMult * PondNormalFlatten );
			float3 Normal = normalize( NormalMap1 + NormalMap2 + NormalMap3 );

			// Depth Transparency
			float WaterFade = 1.0f - saturate( ( PondDepthScale - Input._Depth) * PondDepthContrast ) ;

			// Color
			float3 WaterColorMap = lerp( WaterColorAndSpec.rgb, _WaterColorMapTint, _WaterColorMapTintFactor ) * _NightWaterAdjustment;

			// Foam
			float FoamFactor = GameCalcPondFoam( Input._WorldUV, Input._WorldSpacePos.xz, Input._Depth, Input._FlowFoamMask, Input._FlowNormal );

			// Prelight color
			float Facing = 1.0f - max( dot( Normal, ToCameraDir ), 0.0f );
			float3 WaterDiffuse = lerp( _WaterColorDeep, _WaterColorShallow, Facing );
			WaterDiffuse *= _WaterDiffuseMultiplier;

			// Light
			SWaterLightingProperties lightingProperties;
			lightingProperties._WorldSpacePos = Input._WorldSpacePos;
			lightingProperties._ToCameraDir = ToCameraDir;
			lightingProperties._Normal = Normal;
			lightingProperties._Diffuse = WaterDiffuse + FoamFactor;
			lightingProperties._Glossiness = lerp( PondGlossScale, GlossMap, _WaterZoomedInZoomedOutFactor );
			lightingProperties._SpecularColor = vec3( PondSpecular );
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness( lightingProperties._Glossiness ) * _WaterGlossScale;

			// Ocean specular
			float3 DiffuseLight = vec3( 0.0f );
			float3 SpecularLight = vec3( 0.0f );
			CalculateSunLight( lightingProperties, 1.0f, _WaterToSunDir, DiffuseLight, SpecularLight );
			float3 FinalColor = ComposeLight( lightingProperties, 1.0f, _WaterToSunDir, DiffuseLight, SpecularLight * _WaterSpecularFactor );
			FinalColor *= WaterFade;

			// Cubemap reflection
			float3 Reflection = CalcReflection( Normal, ToCameraDir );
			float FresnelFactor = Fresnel( abs( dot( lightingProperties._ToCameraDir, Normal ) ), _WaterFresnelBias, max( _WaterFresnelPow, WaterFresnelPowMin ) ) * WaterFade;
			FinalColor += lerp( WaterColorMap, Reflection, FresnelFactor );

			// Fade
			#ifdef JOMINIWATER_BORDER_LERP
				float ExtraFade = 1.0f - ( Input._WorldUV.x - 1.0f ) / JOMINIWATER_BorderLerpSize;
				WaterFade *= ExtraFade;
			#endif

			return float4( FinalColor, WaterFade );
		}

		float4 GameCalcWaterUi( in SWaterParameters Input, uint InstanceIndex )
		{

			SWaterMeshShaderData UserData;
			UserData = GetWaterMeshShaderData( InstanceIndex );

			float3 ToCamera = CameraPosition.xyz - Input._WorldSpacePos;
			float3 ToCameraDir = normalize( ToCamera );

			// Ocean fade
			float FadeStart = OceanDistanceEnd - OceanDistanceStart;
			float DistanceBlend = FadeStart - CameraPosition.y + OceanDistanceStart;
			DistanceBlend = RemapClamped( DistanceBlend, 0.0, FadeStart, 0.0, 1.0 );

			// Normals
			Input._WorldSpacePos.z -= GlobalTime * UiWaterBoatSpeed * UserData._ShipSpeed;
			float2 UVCoord = Input._WorldSpacePos.xz * float2( 1.0, -1.0 ) * UiWaterNormalUvScale;
			float3 NormalMap1 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, UiWaterWave1Scale, _WaterWave1Rotation, JOMINIWATER_GlobalTime * _WaterWave1Speed * UiWaterWaveSpeed, UiWaterNormalFlatten );
			float3 NormalMap2 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, UiWaterWave2Scale, _WaterWave2Rotation, JOMINIWATER_GlobalTime * _WaterWave2Speed * UiWaterWaveSpeed, UiWaterNormalFlatten );
			float3 NormalMap3 = SampleNormalMapTexture( AmbientNormalTexture, UVCoord, UiWaterWave3Scale, _WaterWave3Rotation, JOMINIWATER_GlobalTime * _WaterWave3Speed * UiWaterWaveSpeed, UiWaterNormalFlatten );
			float3 Normal = NormalMap1 + NormalMap2 + NormalMap3;
			Normal = normalize( Normal + Input._FlowNormal );

			float FoamFactor = GameCalcOceanWaves( UVCoord, Input._WorldSpacePos.xz * UiWaterNormalUvScale * 5.0, Input._FlowFoamMask, Input._FlowNormal, 0.8 );

			// Prelight color
			float Facing = 1.0f - max( dot( Normal, ToCameraDir ), 0.0f );
			float3 WaterDiffuse = lerp( _WaterColorDeep, _WaterColorShallow, Facing );
			WaterDiffuse *= _WaterDiffuseMultiplier;

			// Light
			SWaterLightingProperties lightingProperties;
			lightingProperties._WorldSpacePos = Input._WorldSpacePos;
			lightingProperties._ToCameraDir = ToCameraDir;
			lightingProperties._Normal = Normal;
			lightingProperties._Diffuse = WaterDiffuse + FoamFactor;
			lightingProperties._Glossiness = UiWaterGlossScale;
			lightingProperties._SpecularColor = vec3( UiWaterSpecular );
			lightingProperties._NonLinearGlossiness = GetNonLinearGlossiness( lightingProperties._Glossiness );

			// Ocean specular
			float3 DiffuseLight = vec3( 0.0f );
			float3 SpecularLight = vec3( 0.0f );
			float3 ToSun = normalize( UiWaterToSun );
			CalculateSunLight( lightingProperties, 1.0f, ToSun, DiffuseLight, SpecularLight );
			float3 FinalColor = ComposeLight( lightingProperties, 1.0f, ToSun, DiffuseLight, SpecularLight * _WaterSpecularFactor );

			// Cubemap reflection
			float3 Reflection = CalcReflection( Normal, ToCameraDir );
			float FresnelFactor = Fresnel( abs( dot( lightingProperties._ToCameraDir, Normal ) ), UiWaterWaterFresnelBias, UiWaterFresnelPow );
			FinalColor += lerp( UiWaterColor, Reflection, FresnelFactor );

			return float4( FinalColor, 1.0 );
		}

		float4 GameCalcRiver( in VS_OUTPUT_RIVER Input )
		{
			float Depth = CalcDepth( Input.UV );

			SWaterParameters Params;
			Params._ScreenSpacePos = Input.Position;
			Params._WorldSpacePos = Input.WorldSpacePos;
			Params._WorldUV = Input.WorldSpacePos.xz / MapSize;
			Params._WorldUV.y = 1.0f - Params._WorldUV.y;
			Params._Depth = Depth * Input.Width + 0.1f;
			Params._NoiseScale = _NoiseScale;
			Params._WaveSpeedScale = _NoiseSpeed;
			Params._WaveNoiseFlattenMult = _FlattenMult;

			// Flow Movement
			float2 FlowNormalUV = Input.UV.yx * float2( 1.0f, -1.0f );
			FlowNormalUV *= float2( Input.Width, 1.0f ) * _FlowNormalUvScale;
			FlowNormalUV.y += GlobalTime * _FlowNormalSpeed;
			float4 FlowNormalSample = PdxTex2D( FlowNormalTexture, FlowNormalUV );

			float3 FlowNormal = UnpackNormal( FlowNormalSample ).xzy;
			FlowNormal.y *= _WaterFlowNormalFlatten * _FlattenMult * saturate( dot( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) ) );
			Params._FlowNormal = normalize( FlowNormal );
			Params._FlowFoamMask = FlowNormalSample.a * _RiverFoamFactor;

			// Water color
			float4 Color = GameCalcWater( Params );

			// Sampled bottom texture
			float2 BottomUV = float2( Input.UV.x * _TextureUvScale, Input.UV.y );
			float4 BottomDiffuseSample = PdxTex2D( BottomDiffuse, BottomUV );

			// Ocean and river connection fade
			#if defined( JOMINI_REFRACTION_ENABLED )
				Color.a = BottomDiffuseSample.a;
				Color.a *= Input.Transparency * saturate( ( Input.DistanceToMain - 0.1f ) * 5.0f );
			#else
				// Hack to use river bottom textures when refraction is disabled
				float4 BottomPropertiesSample = PdxTex2D( BottomProperties, BottomUV );
				float4 BottomNormalSample = PdxTex2D( BottomNormal, BottomUV );
				float3 BottomNormalUnpacked = UnpackRRxGNormal( BottomNormalSample );

				// Normals
				float3 Normal = normalize( Input.Normal );
				float3 Tangent = normalize( Input.Tangent );
				float3 Bitangent = normalize( cross( Normal, Tangent ) );

				float3x3 TBN = Create3x3( normalize( Tangent ), normalize( Bitangent ), Normal );
				BottomNormalUnpacked = normalize( mul( BottomNormalUnpacked, TBN ) );

				// Light
				float4 ShadowProj = mul( ShadowMapTextureMatrix, float4( Input.WorldSpacePos, 1.0 ) );
				float ShadowTerm = CalculateShadow( ShadowProj, ShadowMap );
				SMaterialProperties MaterialProps = GetMaterialProperties( BottomDiffuseSample.rgb, BottomNormalUnpacked, BottomPropertiesSample.a, BottomPropertiesSample.g, BottomPropertiesSample.b );
				SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowTerm );
				BottomDiffuseSample.rgb = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );

				// Bottom Color
				Color.rgb = lerp( Color.rgb, BottomDiffuseSample.rgb, saturate( pow( BottomNormalSample.b, 3.0f ) ) );
				Color.a = BottomDiffuseSample.a;
				Color.a *= Input.Transparency * saturate( ( Input.DistanceToMain - 0.1f ) * 5.0f );
			#endif

			// Edge fade
			float EdgeFade1 = smoothstep( 0.0f, _BankFade, Input.UV.y );
			float EdgeFade2 = smoothstep( 0.0f, _BankFade, 1.0f - Input.UV.y );
			Color.a *= EdgeFade1 * EdgeFade2;

			return Color;
		}

	]]
}