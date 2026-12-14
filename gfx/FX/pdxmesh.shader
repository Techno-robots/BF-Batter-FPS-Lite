Includes = {
	"cw/pdxmesh.fxh"
	"cw/pdxmesh_buffers.fxh"
	"cw/terrain.fxh"
	"cw/utility.fxh"
	"cw/curve.fxh"
	"cw/shadow.fxh"
	"cw/camera.fxh"
	"cw/heightmap.fxh"
	"cw/alpha_to_coverage.fxh"

	"jomini/jomini_lighting.fxh"
	"jomini/jomini_water.fxh"
	"jomini/jomini_mapobject.fxh"
	"jomini/jomini_province_overlays.fxh"

	"dynamic_masks.fxh"
	"pdxmesh_functions.fxh"
	"sharedconstants.fxh"
	"fog_of_war.fxh"
	"distance_fog.fxh"
	"coloroverlay.fxh"
	"ssao_struct.fxh"
	"constants_ig_colors.fxh"
	"harvest_condition.fxh"
	"utility_game.fxh"
	"pdxmesh_ship_variables.fxh"
	"glass.fxh"
	"seasons.fxh"
	"material_debug.fxh"
}

PixelShader =
{
	TextureSampler DiffuseMap
	{
		Ref = PdxTexture0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler PropertiesMap
	{
		Ref = PdxTexture1
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler NormalMap
	{
		Ref = PdxTexture2
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler ShadowMap
	{
		Ref = PdxShadowmap
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		CompareFunction = less_equal
		SamplerType = "Compare"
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

	TextureSampler PapermapEnvironmentMap
	{
		Ref = PapermapEnvTextureRef
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Clamp"
		SampleModeV = "Clamp"
		Type = "Cube"
	}

	TextureSampler TextureIndex3
	{
		Index = 3
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler TextureIndex5
	{
		Index = 5
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler TextureIndex6
	{
		Index = 6
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}

	TextureSampler CompanyTexture
	{
		Ref = PdxMeshCustomTexture0
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Wrap"
	}
	BufferTexture CountryUnitColorBuffer01
	{
		Ref = CountryUnitColors01
		type = float4
	}
	BufferTexture CountryUnitColorBuffer02
	{
		Ref = CountryUnitColors02
		type = float4
	}
	BufferTexture CountryUnitColorBuffer03
	{
		Ref = CountryUnitColors03
		type = float4
	}
}

VertexStruct VS_OUTPUT
{
	float4 Position			: PDX_POSITION;
	float3 Normal			: TEXCOORD0;
	float3 Tangent			: TEXCOORD1;
	float3 Bitangent		: TEXCOORD2;
	float2 UV0				: TEXCOORD3;
	float2 UV1				: TEXCOORD4;
	float3 WorldSpacePos	: TEXCOORD5;
	uint InstanceIndex 	: TEXCOORD6;
};


VertexShader =
{
	Code
	[[
		VS_OUTPUT ConvertOutput( VS_OUTPUT_PDXMESH In )
		{
			VS_OUTPUT Out;

			Out.Position = In.Position;
			Out.Normal = In.Normal;
			Out.Tangent = In.Tangent;
			Out.Bitangent = In.Bitangent;
			Out.UV0 = In.UV0;
			Out.UV1 = In.UV1;
			Out.WorldSpacePos = In.WorldSpacePos;
			return Out;
		}
	]]

	MainCode VS_standard
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT"
		Code
		[[
			PDX_MAIN
			{
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );

				#if defined( WINDTRANSFORM ) && !defined( GUI_SHADER )
					#if defined( TREE_BUSH )
						Input.Position = WindTransformBush( Input.Position, WorldMatrix );
					#elif defined( TREE_MEDIUM )
						Input.Position = WindTransformMedium( Input.Position, WorldMatrix );
					#elif defined( TREE_TALL )
						Input.Position = WindTransformTall( Input.Position, WorldMatrix );
					#else
						Input.Position = WindTransform( Input.Position, WorldMatrix );
					#endif
				#endif

				#ifdef SNAP_TO_WATER
					Input.Position.y = SnapToWaterLevel( Input.Position.y, WorldMatrix );
				#endif

				VS_OUTPUT Out = ConvertOutput( PdxMeshVertexShaderStandard( Input ) );
				Out.InstanceIndex = Input.InstanceIndices.y;

				#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
					Out.Normal = SimpleRotateNormalToTerrain( Out.Normal, Out.WorldSpacePos.xz );
				#endif

				return Out;
			}
		]]
	}
	MainCode VS_standard_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;

				#ifdef SNAP_TO_WATER
					float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
					Input.Position.y = SnapToWaterLevel( Input.Position.y, WorldMatrix );
				#endif

				Out = PdxMeshVertexShaderShadowStandard( Input );
				return Out;
			}
		]]
	}

	MainCode VS_mapobject
	{
		Input = "VS_INPUT_PDXMESH_MAPOBJECT"
		Output = "VS_OUTPUT"
		Code
		[[
			PDX_MAIN
			{
				float4x4 WorldMatrix = UnpackAndGetMapObjectWorldMatrix( Input.Index24_Packed1_Opacity6_Sign1 );

				#if defined( WINDTRANSFORM ) && !defined( GUI_SHADER )
					#if defined( TREE_BUSH )
						Input.Position = WindTransformBush( Input.Position, WorldMatrix );
					#elif defined( TREE_MEDIUM )
						Input.Position = WindTransformMedium( Input.Position, WorldMatrix );
					#elif defined( TREE_TALL )
						Input.Position = WindTransformTall( Input.Position, WorldMatrix );
					#else
						Input.Position = WindTransform( Input.Position, WorldMatrix );
					#endif
				#endif

				#ifdef SNAP_TO_WATER
					Input.Position.y = SnapToWaterLevel( Input.Position.y, WorldMatrix );
				#endif

				VS_OUTPUT Out = ConvertOutput( PdxMeshVertexShader( PdxMeshConvertInput( Input ), 0/*Not supported*/, UnpackAndGetMapObjectWorldMatrix( Input.Index24_Packed1_Opacity6_Sign1 ) ) );
				Out.InstanceIndex = Input.Index24_Packed1_Opacity6_Sign1;

				#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
					Out.Normal = SimpleRotateNormalToTerrain( Out.Normal, Out.WorldSpacePos.xz );
				#endif

				return Out;
			}
		]]
	}
	MainCode VS_mapobject_shadow
	{
		Input = "VS_INPUT_PDXMESH_MAPOBJECT"
		Output = "VS_OUTPUT_MAPOBJECT_SHADOW"
		Code
		[[
			PDX_MAIN
			{
				uint InstanceIndex;
				float Opacity;
				UnpackMapObjectInstanceData( Input.Index24_Packed1_Opacity6_Sign1, InstanceIndex, Opacity );
				float4x4 WorldMatrix = GetWorldMatrixMapObject( InstanceIndex );

				#ifdef SNAP_TO_WATER
					Input.Position.y = SnapToWaterLevel( Input.Position.y, WorldMatrix );
				#endif

				VS_OUTPUT_MAPOBJECT_SHADOW Out = ConvertOutputMapObjectShadow( PdxMeshVertexShaderShadow( PdxMeshConvertInput( Input ), 0/*Not supported*/, WorldMatrix ) );
				Out.Index24_Packed1_Opacity6_Sign1 = Input.Index24_Packed1_Opacity6_Sign1;
				return Out;
			}
		]]
	}

	MainCode VS_sine_animation
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT Out;

				float4 Position = float4( Input.Position.xyz, 1.0 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );

				// Wave animation
				SStandardMeshUserData UserData = GetStandardMeshUserData( Input.InstanceIndices.y );
				CalculateSineAnimation( Input.UV1, Position.xyz, Input.Normal, Input.Tangent, UserData._RandomValue );

				#ifdef SNAP_TO_WATER
					Position.y = SnapToWaterLevel( Position.y, WorldMatrix );
				#endif

				Out.Normal = normalize( mul( CastTo3x3( WorldMatrix ), Input.Normal ) );
				Out.Tangent = normalize( mul( CastTo3x3( WorldMatrix ), Input.Tangent ) );
				Out.Bitangent = normalize( cross( Out.Normal, Out.Tangent ) * Input.Tangent.w );

				#ifdef PDX_MESH_SKINNED
					int JointsInstanceIndex =  Input.InstanceIndices.x;
					float4 vWeight = float4( Input.BoneWeight.xyz, 1.0 - Input.BoneWeight.x - Input.BoneWeight.y - Input.BoneWeight.z );
					float4 vSkinnedPosition = vec4( 0.0 );
					for( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
					{
						int nIndex = int( Input.BoneIndex[i] );
						float4x4 VertexMatrix = PdxMeshGetJointVertexMatrix( nIndex + JointsInstanceIndex );
						vSkinnedPosition += mul( VertexMatrix, Position ) * vWeight[ i ];
					}
					Out.Position = mul( WorldMatrix, vSkinnedPosition );
				#else
					Out.Position = mul( WorldMatrix, Position );

					#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
						Out.Position.xyz = SnapVerticesToTerrain( Out.Position.xz, Input.Position.y, WorldMatrix );
					#endif
				#endif

				Out.WorldSpacePos = Out.Position.xyz;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, Out.Position );

				Out.UV0 = Input.UV0;
				Out.UV1 = Input.UV1;

				Out.InstanceIndex = Input.InstanceIndices.y;

				return Out;
			}
		]]
	}
	MainCode VS_sine_animation_shadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;

				float4 Position = float4( Input.Position.xyz, 1.0 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );

				#ifdef SNAP_TO_WATER
					Position.y = SnapToWaterLevel( Position.y, WorldMatrix );
				#endif

				// Wave Animation
				SStandardMeshUserData UserData = GetStandardMeshUserData( Input.InstanceIndices.y );
				CalculateSineAnimation( Input.UV1, Position.xyz, Input.Normal, Input.Tangent, UserData._RandomValue );

				#ifdef PDX_MESH_SKINNED
					int JointsInstanceIndex =  Input.InstanceIndices.x;
					float4 vWeight = float4( Input.BoneWeight.xyz, 1.0 - Input.BoneWeight.x - Input.BoneWeight.y - Input.BoneWeight.z );
					float4 vSkinnedPosition = vec4( 0.0 );
					for( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
					{
						int nIndex = int( Input.BoneIndex[i] );
						float4x4 VertexMatrix = PdxMeshGetJointVertexMatrix( nIndex + JointsInstanceIndex );
						vSkinnedPosition += mul( VertexMatrix, Position ) * vWeight[ i ];
					}
					Out.Position = mul( WorldMatrix, vSkinnedPosition );
				#else
					Out.Position = mul( WorldMatrix, Position );

					#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
						Out.Position.xyz = SnapVerticesToTerrain( Out.Position.xz, Input.Position.y, WorldMatrix );
					#endif
				#endif

				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, Out.Position );
				Out.UV_InstanceIndex.xy = Input.UV0;
				Out.UV_InstanceIndex.z = Input.InstanceIndices.y;

				return Out;
			}
		]]
	}

	MainCode VS_sine_animation_mapobject
	{
		Input = "VS_INPUT_PDXMESH_MAPOBJECT"
		Output = "VS_OUTPUT"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT Out;

				float4 Position = float4( Input.Position.xyz, 1.0 );
				float4x4 WorldMatrix = UnpackAndGetMapObjectWorldMatrix( Input.Index24_Packed1_Opacity6_Sign1 );

				#ifdef SNAP_TO_WATER
					Position.y = SnapToWaterLevel( Position.y, WorldMatrix );
				#endif

				// Wave animation
				SStandardMeshUserData UserData = GetStandardMeshUserData( Input.Index24_Packed1_Opacity6_Sign1 );
				CalculateSineAnimation( Input.UV1, Position.xyz, Input.Normal, Input.Tangent, UserData._RandomValue );

				Out.Normal = normalize( mul( CastTo3x3( WorldMatrix ), Input.Normal ) );
				Out.Tangent = normalize( mul( CastTo3x3( WorldMatrix ), Input.Tangent ) );
				Out.Bitangent = normalize( cross( Out.Normal, Out.Tangent ) * Input.Tangent.w );
				Out.Position = mul( WorldMatrix, Position );
				#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
					Out.Position.xyz = SnapVerticesToTerrain( Out.Position.xz, Input.Position.y, WorldMatrix );
				#endif
				Out.WorldSpacePos = Out.Position.xyz;
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, Out.Position );

				Out.UV0 = Input.UV0;
				Out.UV1 = Input.UV1;

				Out.InstanceIndex = Input.Index24_Packed1_Opacity6_Sign1;

				return Out;
			}
		]]
	}
	MainCode VS_sine_animation_shadow_mapobject
	{
		Input = "VS_INPUT_PDXMESH_MAPOBJECT"
		Output = "VS_OUTPUT_MAPOBJECT_SHADOW"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MAPOBJECT_SHADOW Out;

				float4 Position = float4( Input.Position.xyz, 1.0 );
				float4x4 WorldMatrix = UnpackAndGetMapObjectWorldMatrix( Input.Index24_Packed1_Opacity6_Sign1 );

				#ifdef SNAP_TO_WATER
					Position.y = SnapToWaterLevel( Position.y, WorldMatrix );
				#endif

				// Wave Animation
				SStandardMeshUserData UserData = GetStandardMeshUserData( Input.Index24_Packed1_Opacity6_Sign1 );
				CalculateSineAnimation( Input.UV1, Position.xyz, Input.Normal, Input.Tangent, UserData._RandomValue );

				Out.Position = mul( WorldMatrix, Position );
				#ifdef PDX_MESH_SNAP_VERTICES_TO_TERRAIN
					Out.Position.xyz = SnapVerticesToTerrain( Out.Position.xz, Input.Position.y, WorldMatrix );
				#endif
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, Out.Position );
				Out.Index24_Packed1_Opacity6_Sign1 = Input.Index24_Packed1_Opacity6_Sign1;

				return Out;
			}
		]]
	}
}


PixelShader =
{
	Code
	[[
		float ApplyOpacity( float BaseAlpha, float2 NoiseCoordinate, in uint InstanceIndex )
		{
		#ifdef JOMINI_MAP_OBJECT
			float Opacity = UnpackAndGetMapObjectOpacity( InstanceIndex );
		#else
			float Opacity = PdxMeshGetOpacity( InstanceIndex );
		#endif
			return PdxMeshApplyOpacity( BaseAlpha, NoiseCoordinate, Opacity );
		}

		void GetCoffeeProperties( inout SLightingProperties LightingProps, inout SMaterialProperties MaterialProps, float3 Diffuse, float3 Normal, float4 Properties )
		{
			LightingProps._LightIntensity = 0.0;
			LightingProps._CubemapIntensity = 4.0;
			MaterialProps = GetMaterialProperties( Diffuse, Normal, Properties.a, Properties.g, Properties.b );
		}
	]]
	MainCode PS_standard
	{
		Input = "VS_OUTPUT"
		Output = "PS_COLOR_SSAO"
		Code
		[[
			#ifndef DIFFUSE_UV_SET
				#define DIFFUSE_UV_SET Input.UV0
			#endif
			#ifndef NORMAL_UV_SET
				#define NORMAL_UV_SET Input.UV0
			#endif
			#ifndef PROPERTIES_UV_SET
				#define PROPERTIES_UV_SET Input.UV0
			#endif
			#ifndef UNIQUE_UV_SET
				#define UNIQUE_UV_SET Input.UV1
			#endif

			PDX_MAIN
			{
				PS_COLOR_SSAO Out;

				#if defined( UNDERWATER ) && ( defined( GLASS ) || defined( NO_REFRACTION ) )
					clip( -1 );
				#endif

				#if defined( GUI_SHADER )
					clip( Input.WorldSpacePos.y + 0.005 ); // Small offset to avoid issues
				#endif

				#if defined( HUB_BUILDING )
					SBuildingMeshUserdata UserData = GetBuildingMeshUserData( Input.InstanceIndex );
				#elif defined( DYNAMIC_SHIP_SHADER )
					SShipMeshUserData UserData = GetShipMeshUserData( Input.InstanceIndex );
				#else
					SStandardMeshUserData UserData = GetStandardMeshUserData( Input.InstanceIndex );
				#endif

				float2 MapCoords = Input.WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
				float2 ProvinceCoords = Input.WorldSpacePos.xz / _ProvinceMapSize;
				float LocalHeight = Input.WorldSpacePos.y - GetHeight( Input.WorldSpacePos.xz );

				float4 Diffuse = PdxTex2D( DiffuseMap, DIFFUSE_UV_SET );
				float4 Properties = PdxTex2D( PropertiesMap, PROPERTIES_UV_SET );

				MATERIAL_DEBUG_TEXTURES( Diffuse, Properties, Input.UV0, DiffuseMap );
				MATERIAL_DEBUG_UV1( Input.UV1 );

				int CountryIndex = SampleCountryIndex( MapCoords );

				// Alpha
				Diffuse.a = ApplyOpacity( Diffuse.a, Input.Position.xy, Input.InstanceIndex );
				#ifdef ALPHA_TO_COVERAGE
					Diffuse.a = RescaleAlphaByMipLevel( Diffuse.a, DIFFUSE_UV_SET, DiffuseMap );
					Diffuse.a = SharpenAlpha( Diffuse.a, 0.5f );
				#endif
				clip( Diffuse.a - 0.001f );

				#if defined( SAIL_DAMAGE )
					SShipMeshUserData SailUserData = GetShipMeshUserData( Input.InstanceIndex );
					float3 SailDamageMask = PdxTex2D( TextureIndex3, Input.UV0 * SailDamageTiling ).rgb;
					clip( SailDamageMask.r - SailUserData._Damage );
					float SailBurn = SailDamageMask.b * saturate( ( SailUserData._Damage - SailDamageMask.g ) / SailBurnFadeIn );
					Diffuse.rgb *= lerp( 1.0, SailBurnDarkness, SailBurn );
				#endif

				// Normal calculation
				float4 NormalSample = PdxTex2D( NormalMap, NORMAL_UV_SET );

				// Harvest Condition
				#if !defined( GUI_SHADER ) && defined( HUB_BUILDING ) && !defined( LOW_QUALITY_SHADERS )
					ApplyHarvestConditionBuilding( Diffuse, NormalSample, Properties, MapCoords, DIFFUSE_UV_SET + UNIQUE_UV_SET * 0.1 );
				#endif

				float3 InNormal = normalize( Input.Normal );
				float3x3 TBN = Create3x3( normalize( Input.Tangent ), normalize( Input.Bitangent ), InNormal );
				float3 Normal = normalize( mul( UnpackRRxGNormal( NormalSample ), TBN ) );

				MATERIAL_DEBUG_NORMAL_MAP( NormalSample, UnpackRRxGNormal( NormalSample ), InNormal );

				#if defined( TWO_SIDED )
					float3 LookDir = normalize( CameraPosition - Input.WorldSpacePos );
					if ( dot( InNormal, LookDir ) < 0.0 )
					{
						Normal = -Normal;
					}
				#endif

				// Snow on anything the map places and never moves; units keep their per-entity transforms and stay clear.
				#if !defined( GUI_SHADER ) && !defined( LOW_QUALITY_SHADERS ) && ( defined( HUB_BUILDING ) || defined( STATIC_MAP_MESH ) || defined( MAP_OBJECT_HIGHLIGHT ) )
					#if defined( SEASON_ROAD_SURFACE )
						float SeasonRoadSurface = 1.0;
					#else
						float SeasonRoadSurface = 0.0;
					#endif
					ApplySeasonsMesh( Diffuse, Properties, Normal, Input.WorldSpacePos, MapCoords, SeasonRoadSurface );
				#endif

				// Country colors
				#if defined( UNIT_COLOR ) || defined( UNIT_COLOR_DEBUG )
					float4 UnitChannelMask = PdxTex2D( TextureIndex6, DIFFUSE_UV_SET );

					#if !defined( UNIT_COLOR_DEBUG )
						CountryIndex = UserData._CountryIndex;
					#endif

					float3 CountryColor01 = ToLinear( PdxReadBuffer4( CountryUnitColorBuffer01, CountryIndex ).rgb );
					float3 CountryColor02 = ToLinear( PdxReadBuffer4( CountryUnitColorBuffer02, CountryIndex ).rgb );
					float3 CountryColor03 = ToLinear( PdxReadBuffer4( CountryUnitColorBuffer03, CountryIndex ).rgb );

					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * CountryColor01 * UnitChannelMask.r, UnitChannelMask.r );
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * CountryColor02 * UnitChannelMask.g, UnitChannelMask.g );
					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * CountryColor03 * UnitChannelMask.b, UnitChannelMask.b );
				#endif

				// Powerbloc color
				#if defined( PB_COLOR )
					float4 PbChannelMask = PdxTex2D( TextureIndex6, DIFFUSE_UV_SET );
					float3 PowerBlocColor = ToLinear( GetPowerBlocColor( UserData._PowerBlocIndex ) );

					Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * PowerBlocColor * PbChannelMask.r, PbChannelMask.r );
				#endif

				// Standard of living
				#ifdef SOL_VISUALS
					float SolValue = GetUserDataPrettyValue( Input.InstanceIndex );
					ApplyStandardOfLiving( Diffuse.rgb, DIFFUSE_UV_SET, SolValue, Input.WorldSpacePos, InNormal );
				#endif

				// Coa Flag - Second UV Set
				#if defined( COA_TEXTURE ) || defined( COA_TEXTURE_OVERLAY )
					float2 CoaUV = mod( UNIQUE_UV_SET, 1.0 );
					CountryIndex = UserData._CountryIndex;

					if ( UserData._PowerBlocIndex >= 0 )
					{
						#if defined( PB_TEXTURE_MEMBER_01 )
							CountryIndex = (int)PdxReadBuffer4( PowerBlocMiscDataBuffer, UserData._PowerBlocIndex ).r;
						#elif defined( PB_TEXTURE_MEMBER_02 )
							CountryIndex = (int)PdxReadBuffer4( PowerBlocMembersDataBuffer, UserData._PowerBlocIndex ).r;
						#elif defined( PB_TEXTURE_MEMBER_03 )
							CountryIndex = (int)PdxReadBuffer4( PowerBlocMembersDataBuffer, UserData._PowerBlocIndex ).g;
						#elif defined( PB_TEXTURE_MEMBER_04 )
							CountryIndex = (int)PdxReadBuffer4( PowerBlocMembersDataBuffer, UserData._PowerBlocIndex ).b;
						#elif defined( PB_TEXTURE_MEMBER_05 )
							CountryIndex = (int)PdxReadBuffer4( PowerBlocMembersDataBuffer, UserData._PowerBlocIndex ).a;
						#endif
					}

					float4 CoaOffsetScale = PdxReadBuffer4( CountryCoaUvBuffer, CountryIndex );
					CoaUV = CoaOffsetScale.xy + CoaUV * CoaOffsetScale.zw;

					float3 CoaColor = ToLinear( PdxTex2D( CoaAtlas, CoaUV ).rgb );

					if ( UNIQUE_UV_SET.x > 0.0 && UNIQUE_UV_SET.x < 1.0 && UNIQUE_UV_SET.y > 0.0 && UNIQUE_UV_SET.y < 1.0 )
					{
						#if defined( COA_TEXTURE_OVERLAY )
							Diffuse.rgb = Overlay( Diffuse.rgb, CoaColor );
						#else
							Diffuse.rgb *= CoaColor;
						#endif
					}
				#endif

				// PowerBloc Emblem - Second UV Set
				#if defined( PB_TEXTURE ) || defined( PB_TEXTURE_OVERLAY )
					float2 PbUv = mod( UNIQUE_UV_SET, 1.0 );
					float4 PbOffsetScale = PdxReadBuffer4( PowerBlocUvBuffer, UserData._PowerBlocIndex );
					PbUv = PbOffsetScale.xy + PbUv * PbOffsetScale.zw;

					float4 PowerBlocCoaColor = ToLinear( PdxTex2D( PowerBlocAtlas, PbUv ) );
					PowerBlocCoaColor.rgb *= DECAL_COLOR_MULTIPLIER;

					if ( UNIQUE_UV_SET.x > 0.0 && UNIQUE_UV_SET.x < 1.0 && UNIQUE_UV_SET.y > 0.0 && UNIQUE_UV_SET.y < 1.0 )
					{
						#if defined( PB_TEXTURE_OVERLAY )
							Diffuse.rgb = Overlay( Diffuse.rgb, PowerBlocCoaColor.rgb );
						#else
							Diffuse.rgb = lerp( Diffuse.rgb, PowerBlocCoaColor.rgb, PowerBlocCoaColor.a );
						#endif
					}
				#endif

				// Company Icon
				#if defined( HUB_BUILDING ) && defined( HUB_COMPANY_SIGN )
					if ( UserData._HasCompanyTexture >= 1.0 )
					{
						float2 IconUv = mod( UNIQUE_UV_SET, 1.0 );
						if ( UNIQUE_UV_SET.x > 0.0 && UNIQUE_UV_SET.x < 1.0 && UNIQUE_UV_SET.y > 0.0 && UNIQUE_UV_SET.y < 1.0 )
						{
							float4 CompanyColor = ToLinear( PdxTex2D( CompanyTexture, IconUv ) );
							CompanyColor.rgb *= DECAL_COLOR_MULTIPLIER;
							Diffuse.rgb = lerp( Diffuse.rgb, CompanyColor.rgb, CompanyColor.a );
						}
					}
					else
					{
						clip( -1 ); // Hide object if no company
					}
				#endif

				// Devastation
				#if !defined( GUI_SHADER )
					ApplyDevastationBuilding( Diffuse.rgb, Input.WorldSpacePos.xz, LocalHeight, DIFFUSE_UV_SET );
				#endif

				// Building hover highlight ( city buildings via HUB_BUILDING, monuments via MAP_OBJECT_HIGHLIGHT )
				#if defined( HUB_BUILDING ) || defined( MAP_OBJECT_HIGHLIGHT )
					Diffuse.rgb = ApplyBuildingHighlight( Diffuse.rgb, GetUserDataBuildingHighlight( Input.InstanceIndex ), InNormal, Input.WorldSpacePos );
				#endif

				// Revolution flag
				#ifdef REVOLUTIONFLAG
						#if defined( IG_USERDATA )
							uint InterestGroupColorIndex = GetUserDataUint( Input.InstanceIndex );
							float4 InterestGroupColor = GetInterestGroupColorUserdata( InterestGroupColorIndex );
						#else
							float4 InterestGroupColor = GetInterestGroupColorDefine();
						#endif
					Diffuse.rgb = Overlay( Diffuse.rgb, ToLinear( HSVtoRGB( InterestGroupColor.rgb ) ) );
				#endif

				// Baked AO
				#if defined( TINT_COLOR )
					float4 Unique = PdxTex2D( TextureIndex5, UNIQUE_UV_SET );
					Diffuse.rgb = Overlay( Diffuse.rgb, Unique.rgb );
					MATERIAL_DEBUG_TINT( Unique.rgb );
				#endif

				// Bottom tint effect
				float TintAngleModifier = saturate( 1.0 - dot( InNormal, float3( 0.0, 1.0, 0.0 ) ) );	// Removes tint from angles facing upwards
				float TintBlend = ( 1.0 - smoothstep( _MeshTintHeightMin, _MeshTintHeightMax, LocalHeight ) ) * _MeshTintColor.a * TintAngleModifier;
				Diffuse.rgb = lerp(  Diffuse.rgb, Overlay( Diffuse.rgb, _MeshTintColor.rgb ), TintBlend );

				// Dynamic ship effects (Victoria 3 Ultimate Optimizer: skip scorch, fire, ray-box interior & tear atlas on undamaged ships)
				#if defined( DYNAMIC_SHIP_SHADER )
					// VARIABLES
					float ShipDamage = UserData._Damage;
					float HullFireMask = 0.0;
					float TearEdgeFireMask = 0.0;
					float HullScratchesMask = 0.0;
					#if defined( SHIP_INTERIOR )
						Properties.a = 0.65;
						float HasTearSample = 0.0;
						float Tear = 0.0;
						float TearEdgeDamage = 0.0;
					#endif

					if ( ShipDamage > 0.001 )
					{
						float FireUVDistortionStrength = 0.14;

						float2 FullScorchUv = UNIQUE_UV_SET * 1.5;
						float3 FullScorchColor = vec3( 0.04 );

						float NoiseSample = PdxTex2D( TextureIndex3, FullScorchUv ).a;
						float FullScorchMask = LevelsScan( NoiseSample, 0.35, 0.35 );
						Diffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * FullScorchColor, FullScorchMask * ShipDamage );

						float2 PanSpeedA = float2( 0.005, 0.001 ) * 0.23;
						float2 PanSpeedB = float2( 0.010, 0.005 ) * 0.23;
						float2 UVPan02 = float2( -frac( GlobalTime * PanSpeedA.x ), frac( GlobalTime * PanSpeedA.y ) );
						float2 UVPan01 = float2( frac( GlobalTime * PanSpeedB.x ),  frac( GlobalTime * PanSpeedB.y ) );

						float2 UV02 = ( UNIQUE_UV_SET + 0.5 ) * 0.1 + UVPan02;
						float2 UV01 = UNIQUE_UV_SET * 0.2 + UVPan01;

						// Pan and Sample noise for UV distortion
						float Distortion = PdxTex2D( TextureIndex3, UV02 ).a;

						// Apply the UV Distortion
						UV01 += Distortion * FireUVDistortionStrength;
						UV01 *= 7.0;

						// Fire mask blending
						float FireAreaMaskPostion = 1.0;
						if ( ShipDamage > 0.1 )
						{
							FireAreaMaskPostion = lerp( 0.55, 0.18, ShipDamage );
						}
						float FireAreaMask = LevelsScan( NoiseSample, FireAreaMaskPostion, 0.2 );

						// Main fire masks
						float FireMask = PdxTex2D( TextureIndex3, UV01 ).a;
						HullFireMask = LevelsScan( FireMask, 0.0, 1.75 ) * FireAreaMask;
						TearEdgeFireMask = LevelsScan( FireMask, 0.0, 1.75 );

						float HullArea = 1.0;
						if ( UNIQUE_UV_SET.y < 0.0 || UNIQUE_UV_SET.y > 1.0 || UNIQUE_UV_SET.x < 0.0 || UNIQUE_UV_SET.x > 1.0 )
						{
							HullArea = 0.0;
							HullFireMask = 0.0;
						}

						if ( HullFireMask > 0.0001 )
						{
							float2 HullScratchesUv = DIFFUSE_UV_SET * HullScratchesTiling;
							HullScratchesMask = PdxTex2D( TextureIndex5, HullScratchesUv ).a;
						}

						#if defined( SHIP_INTERIOR )
							// Atlas
							float2 TearUv = UNIQUE_UV_SET;
							float2 Ddx = ddx( TearUv );
							float2 Ddy = ddy( TearUv );
							float2 BaseTearUv = TearUv;

							// Damage thresholds for decals
							float ShowTile1 = step( DecalOneDamageThreshold, -0.01 + ShipDamage );
							float ShowTile2 = step( DecalTwoDamageThreshold, -0.01 + ShipDamage );
							float ShowTile3 = step( DecalThreeDamageThreshold, -0.01 + ShipDamage );
							float ShowTile4 = step( DecalFourDamageThreshold, -0.01 + ShipDamage );

							// Decal position and scale (all four decals can overlap and blend)
							float2 AtlasSize = float2( 2.0, 2.0 );

							float2 TearUv1 = BaseTearUv + float2( 0.36, -0.22 ) + UserData._DecalPosition01.xy;
							TearUv1 -= 0.5;
							TearUv1 *= 1.0 / max( UserData._DecalPosition01.z * 0.22, 0.0001 );
							TearUv1 += 0.5;

							float2 TearUv2 = BaseTearUv + float2( 0.15, -0.22 ) + UserData._DecalPosition02.xy;
							TearUv2 -= 0.5;
							TearUv2 *= 1.0 / max( UserData._DecalPosition02.z * 0.22, 0.0001 );
							TearUv2 += 0.5;

							float2 TearUv3 = BaseTearUv + float2( -0.08, -0.22 ) + UserData._DecalPosition03.xy;
							TearUv3 -= 0.5;
							TearUv3 *= 1.0 / max( UserData._DecalPosition03.z * 0.22, 0.0001 );
							TearUv3 += 0.5;

							float2 TearUv4 = BaseTearUv + float2( -0.28, -0.22 ) + UserData._DecalPosition04.xy;
							TearUv4 -= 0.5;
							TearUv4 *= 1.0 / max( UserData._DecalPosition04.z * 0.22, 0.0001 );
							TearUv4 += 0.5;

							float InBounds1 = step( 0.0, TearUv1.x ) * step( 0.0, TearUv1.y ) * step( TearUv1.x, 1.0 ) * step( TearUv1.y, 1.0 );
							float InBounds2 = step( 0.0, TearUv2.x ) * step( 0.0, TearUv2.y ) * step( TearUv2.x, 1.0 ) * step( TearUv2.y, 1.0 );
							float InBounds3 = step( 0.0, TearUv3.x ) * step( 0.0, TearUv3.y ) * step( TearUv3.x, 1.0 ) * step( TearUv3.y, 1.0 );
							float InBounds4 = step( 0.0, TearUv4.x ) * step( 0.0, TearUv4.y ) * step( TearUv4.x, 1.0 ) * step( TearUv4.y, 1.0 );

							float Weight1 = ShowTile1 * InBounds1 * HullArea;
							float Weight2 = ShowTile2 * InBounds2 * HullArea;
							float Weight3 = ShowTile3 * InBounds3 * HullArea;
							float Weight4 = ShowTile4 * InBounds4 * HullArea;

							float TotalTearWeight = Weight1 + Weight2 + Weight3 + Weight4;
							if ( TotalTearWeight > 0.001 )
							{
								HasTearSample = 1.0;
								float4 TearTexture = vec4( 0.0 );
								if ( Weight1 > 0.0 ) { TearTexture += PdxTex2DGrad( TextureIndex3, ( TearUv1 + float2( 0.0, 0.0 ) ) / AtlasSize, Ddx, Ddy ) * Weight1; }
								if ( Weight2 > 0.0 ) { TearTexture += PdxTex2DGrad( TextureIndex3, ( TearUv2 + float2( 1.0, 0.0 ) ) / AtlasSize, Ddx, Ddy ) * Weight2; }
								if ( Weight3 > 0.0 ) { TearTexture += PdxTex2DGrad( TextureIndex3, ( TearUv3 + float2( 0.0, 1.0 ) ) / AtlasSize, Ddx, Ddy ) * Weight3; }
								if ( Weight4 > 0.0 ) { TearTexture += PdxTex2DGrad( TextureIndex3, ( TearUv4 + float2( 1.0, 1.0 ) ) / AtlasSize, Ddx, Ddy ) * Weight4; }

								// TextureChannels and Adjustment
								Tear = saturate( TearTexture.r );
								float ScorchMask = saturate( TearTexture.g );
								TearEdgeDamage = saturate( TearTexture.b ) * ( 1.0 - Tear );

								float3 ScorchColor = vec3( 0.0 );
								float3 PreScorchDiffuse = Diffuse.rgb;
								Diffuse.rgb = lerp( Diffuse.rgb, ScorchColor, ScorchMask );

								// Only run ray-box interior mapping where Tear > 0.0
								if ( Tear > 0.001 )
								{
									float3 LookDir = normalize( CameraPosition - Input.WorldSpacePos.xyz );
									LookDir = normalize( mul( -LookDir, transpose( TBN ) ) );

									float2 BaseUv = DIFFUSE_UV_SET;
									float3 InternalUv = float3( BaseUv * InternalUvTile, InteriorDepth );

									float AdjustedGapSize = GapSize + ( ( 1.0 - GapSize ) / ( 1.0 + InteriorWidth ) * InteriorWidth );
									float2 GapXy = abs( InternalUv.xy );
									GapXy.x *= ( 1.0 ) / ( 1.0 + InteriorWidth );
									GapXy = frac( GapXy );
									GapXy.x = RemapClamped( GapXy.x, AdjustedGapSize, 1.0, 0.0, 1.0 );
									GapXy.y = RemapClamped( GapXy.y, 0.9, 1.0, 0.0, 1.0 );
									float Gap = 1.0 - step( GapXy.x + GapXy.y, 0.0 );
									float3 GapColor = PreScorchDiffuse * 0.5;

									InternalUv.x = mod( InternalUv.x, 1.0 + InteriorWidth );
									InternalUv.y = mod( InternalUv.y, 1.0 );
									float3 size = float3( 1.0 * ( 1.0 + InteriorWidth ), 1.0 * ( 1.0 + InteriorHeight ), 1.0 );
									size.x = RemapClamped( size.x, 0.0, 1.0 + ( InteriorWidth - ( 1.0 - GapSize ) ), 0.0, 1.0 + ( InteriorWidth - ( 1.0 - GapSize ) ) );

									float3 Up = float3( 0.0, 1.0, 0.0 );
									float3 Right = float3( 1.0, 0.0, 0.0 );
									float3 Forward = float3( 0.0, 0.0, -1.0 );

									float2 HitUp = InteriorIntersect( InternalUv, LookDir, Up, size.y, 1.0, 2.0 );
									float2 HitRight = InteriorIntersect( InternalUv, LookDir, Right, size.x, 3.0, 4.0 );
									float2 HitForward = InteriorIntersect( InternalUv, LookDir, Forward, size.z, 5.0, 6.0 );
									float2 NearestHit = InteriorNearest( HitUp, HitRight, HitForward );

									float3 InteriorColor = RenderInterior( NearestHit, InternalUv, LookDir, size, TextureIndex5 );
									InteriorColor = ToLinear( InteriorColor ) * 0.5;

									Diffuse.rgb = lerp( Diffuse.rgb, InteriorColor, Tear );
									Diffuse.rgb = lerp( Diffuse.rgb, GapColor, Gap * Tear );
								}

								Properties.a = lerp( Properties.a, 1.0, Tear );
								Properties.b = lerp( Properties.b, 0.0, Tear );
								Properties.a = lerp( Properties.a, 1.0, ScorchMask );
								Properties.b = lerp( Properties.b, 0.0, ScorchMask );

								Normal.rgb = lerp( Normal.rgb, InNormal, Tear );

								HullFireMask = lerp( HullFireMask, 0.0, Tear );
							}
						#endif
					}
				#endif

				// Colormap blend, pre light
				#if defined( COLORMAP )
					float3 ColorMap = PdxTex2D( ColorTexture, float2( MapCoords.x, 1.0 - MapCoords.y ) ).rgb;
					Diffuse.rgb = SoftLight( Diffuse.rgb, ColorMap, ( 1.0 - Properties.r ) );
				#endif

				// Color overlay, pre light
				#if !defined( NO_COLOROVERLAY ) && !defined( GUI_SHADER ) && !defined( UNDERWATER )
					float3 ColorOverlay;
					float PreLightingBlend;
					float PostLightingBlend;
					GameProvinceOverlayAndBlend( ProvinceCoords, Input.WorldSpacePos, ColorOverlay, PreLightingBlend, PostLightingBlend );
					Diffuse.rgb = ApplyColorOverlay( Diffuse.rgb, ColorOverlay, PreLightingBlend );
				#endif

				// Light and shadow
				float3 Color = Diffuse.rgb;
				Properties.a = ScaleRoughnessByDistance( Properties.a, Input.WorldSpacePos );

				MATERIAL_DEBUG_SHADED( Diffuse.rgb, Properties.a, Normal );
				SMaterialProperties MaterialProps = GetMaterialProperties( Diffuse.rgb, Normal, Properties.a, Properties.g, Properties.b );
				SLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowMap );
				#ifndef LOW_QUALITY_SHADERS
					#ifndef FLATLIGHT
						Color = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );

						// Coffee shader
						#if defined ( COFFEE )
							GetCoffeeProperties( LightingProps, MaterialProps, Diffuse, Normal, Properties );
							Color = CalculateSunLighting( MaterialProps, LightingProps, PapermapEnvironmentMap );
						#endif

						// Second sun
						#ifndef SINGLESUN
							SLightingProperties SecondLightingProps = GetSecondSunLightingProperties( Input.WorldSpacePos, LightingProps._ShadowTerm );
							float3 SecondSunColor = CalculateSecondSunLighting( MaterialProps, SecondLightingProps );
							Color += SecondSunColor;
						#endif
					#endif
				#endif

				// Backlight
				#if defined( BACKLIGHT ) && !defined( SINGLESUN ) && !defined( LOW_QUALITY_SHADERS )
 					AddBacklight( Color, Diffuse.rgb, Normal, SecondLightingProps._ToLightDir );
				#endif

				// Nighttime lights and visuals
				#if defined( EMISSIVE_NIGHT ) || defined( EMISSIVE_NIGHT_RANDOM )
					float ActivationThreshold = 0.05;
					float ShouldActivate = 1.0;
					float4 LightColor = _NightLightColor;

					#if defined( HUB_BUILDING )
						ActivationThreshold = GetUserDataRandomValueCity( Input.InstanceIndex );
						#if defined( EMISSIVE_NIGHT_RANDOM )
							ShouldActivate = clamp( GetUserDataShouldLightActivate( Input.InstanceIndex ), 0.0f, 1.0f );
						#endif
						LightColor = GetUserDataBuildingLightColor( Input.InstanceIndex );
					#endif

					float DayNightModifier = Remap( _DayNightValue, _LightsActivateBegin, _LightsActivateEnd, 0.0, 1.0 );
					float LightValue = saturate( Remap( DayNightModifier, ActivationThreshold, _LightsFadeTime + ActivationThreshold, 0.0, 1.0 ) );
					if ( DayNightModifier > ActivationThreshold )
					{
						#if defined( SHIP_INTERIOR )
							ShouldActivate *= 1.0 - Tear;
						#endif

						Color += NormalSample.b * LightColor.rgb * LightColor.a * LightValue * ShouldActivate;
					}
				#endif

				// Dynamic ship effects
				#if defined( DYNAMIC_SHIP_SHADER )
					if ( HullFireMask * HullScratchesMask > 0.0001 )
					{
						float3 HullSratchesColor = PdxTex2DLod0( FlameVfxLut, saturate( float2( HullFireMask, 0.0 ) ) ).rgb;
						HullSratchesColor *= HullBurnColorStrength;
						Color.rgb = lerp( Color.rgb, HullSratchesColor, HullFireMask * HullScratchesMask );
					}

					// Post light impact decals
					#if defined( SHIP_INTERIOR )
						if ( HasTearSample > 0.0 && TearEdgeDamage > 0.0001 )
						{
							float3 HullTearEdgeColor = PdxTex2DLod0( FlameVfxLut, saturate( float2( TearEdgeFireMask, 0.0 ) ) ).rgb;
							HullTearEdgeColor *= HullBurnColorStrength;
							Color.rgb = lerp( Color.rgb, HullTearEdgeColor, TearEdgeDamage );
						}
					#endif
				#endif

				// Effects, post light
				#if !defined( UNDERWATER )
					#if !defined( NO_COLOROVERLAY ) && !defined( GUI_SHADER )
						Color = ApplyColorOverlay( Color, ColorOverlay, PostLightingBlend );
					#endif
					#if !defined( NO_FOG )
						if( _FlatmapLerp < 1.0 )
						{
							float3 Unfogged = Color;
							Color = ApplyFogOfWar( Color, Input.WorldSpacePos );
							Color = GameApplyDistanceFog( Color, Input.WorldSpacePos );
							Color = lerp( Color, Unfogged, _FlatmapLerp );
						}
					#endif
				#endif

				// Refraction
				#ifdef UNDERWATER
					Diffuse.a = CompressWorldSpace( Input.WorldSpacePos );
				#endif

				// Province Highlight
				#if !defined( GUI_SHADER )
					Color = ApplyHighlight( Color, ProvinceCoords );
				#endif

				// Glass
				#ifdef GLASS
					Color = ApplyGlass( Input.WorldSpacePos, Normal, TBN, Input.Position.xy, PapermapEnvironmentMap, MaterialProps._PerceptualRoughness );
				#endif

				// Flatmap
				#ifdef FLATMAP
				 	float LandMask = PdxTex2DLod0( LandMaskMap, float2( MapCoords.x, 1.0 - MapCoords.y ) ).r;
					Diffuse.a *= ( 1.0 - ( LandMask * ( 1.0 - _FlatmapOverlayLandOpacity ) ) );
				#endif

				// Debug
				DebugReturn( Color, MaterialProps, LightingProps, EnvironmentMap );
				MATERIAL_DEBUG_APPLY_OPAQUE( Color, Diffuse.a );

				// Output
				Out.Color = float4( Color, Diffuse.a );

				// SSAO
				float SSAOFogFade = saturate( 1.0f - GameCalculateDistanceFogFactor( Input.WorldSpacePos ) );
				float3 SSAOColor_ = _SSAOColorMesh.rgb;
				#if !defined( NO_COLOROVERLAY ) && !defined( GUI_SHADER ) && !defined( UNDERWATER )
					SSAOColor_ = SSAOColor_ + PostLightingBlend;
				#endif
				Out.SSAOColor = float4( saturate( SSAOColor_ ), Diffuse.a * SSAOFogFade );
				MATERIAL_DEBUG_SUPPRESS_SSAO( Out.SSAOColor );

				return Out;
			}
		]]
	}

	MainCode PS_flatmap_unit
	{
		Input = "VS_OUTPUT"
		Output = "PS_COLOR_SSAO"
		Code
		[[
			#define DIFFUSE_UV_SET Input.UV0
			#define NORMAL_UV_SET Input.UV0
			#define PROPERTIES_UV_SET Input.UV0
			#define UNIQUE_UV_SET Input.UV1

			PDX_MAIN
			{
				PS_COLOR_SSAO Out;

				SStandardMeshUserData UserData = GetStandardMeshUserData( Input.InstanceIndex );

				// Uv Coords
				float2 MapCoords = Input.WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
				float2 ProvinceCoords = Input.WorldSpacePos.xz / _ProvinceMapSize;

				// Settings;
				float3 OutlineColorPicker = vec3( 0.06 );
				float AlphaMultiplier = 0.95;

				// Texture masks
				float4 UnitMasks = PdxTex2D( DiffuseMap, DIFFUSE_UV_SET );
				UnitMasks.rgb = ToGamma( UnitMasks.rgb );
				float Base = UnitMasks.r;
				float Outline = UnitMasks.g - Base;
				float Inline = UnitMasks.b;

				// Alpha
				float Alpha = saturate( saturate( Inline + Outline ) );
				Alpha = Alpha * AlphaMultiplier;
				Alpha = ApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );

				float4 CountryColor = PdxTex2DLoad0( CountryColors, int2( UserData._CountryIndex, 0 ) );

				// Colors
				float3 Color = OutlineColorPicker;
				Color = lerp( Color, CountryColor, Inline );

				// Color overlay, pre light
				float3 ColorOverlay;
				float PreLightingBlend;
				float PostLightingBlend;
				GameProvinceOverlayAndBlend( ProvinceCoords, Input.WorldSpacePos, ColorOverlay, PreLightingBlend, PostLightingBlend );

				// Flatmap
				#ifdef FLATMAP
				 	float LandMask = PdxTex2DLod0( LandMaskMap, float2( MapCoords.x, 1.0 - MapCoords.y ) ).r;
					Alpha *= ( 1.0 - ( LandMask * ( 1.0 - _FlatmapOverlayLandOpacity ) ) );
				#endif

				// Output
				Out.Color = float4( Color, Alpha );

				float SSAOFogFade = saturate( 1.0f - GameCalculateDistanceFogFactor( Input.WorldSpacePos ) );
				float3 SSAOColor_ = _SSAOColorMesh.rgb;
				#ifndef UNDERWATER
					#ifndef NO_COLOROVERLAY
						SSAOColor_ = SSAOColor_ + PostLightingBlend;
					#endif
				#endif
				Out.SSAOColor = float4( saturate( SSAOColor_ ), Alpha * SSAOFogFade );

				return Out;
			}
		]]
	}


	#////////////////////////////
	#////// Shadow Shaders //////
	#////////////////////////////
	Code
	[[

		void ApplyCompanyClipping( int InstanceIndex )
		{
			#if defined( HUB_BUILDING ) && defined( HUB_COMPANY_SIGN )
				SBuildingMeshUserdata UserData = GetBuildingMeshUserData( InstanceIndex );
				if ( UserData._HasCompanyTexture == 0.0 )
				{
					clip( -1 ); // Hide object if no company
				}
			#endif
		}

	]]

	MainCode PS_standard_shadow
	{
		Input = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
				ApplyCompanyClipping( Input.UV_InstanceIndex.z );

				float Alpha = PdxTex2D( DiffuseMap, Input.UV_InstanceIndex.xy ).a;
				#ifdef PDXMESH_USE_DITHERED_OPACITY
					float Opacity = PdxMeshGetOpacity( uint( Input.UV_InstanceIndex.z + 0.5 ) ); // +0.5 to "round", it seems floating point errors can sneak in when interpolating
					PdxMeshApplyDitheredOpacity( Opacity, Input.Position.xy );
				#endif
				clip( Alpha - 0.1 );
				#if defined( SAIL_DAMAGE )
					SShipMeshUserData SailUserData = GetShipMeshUserData( uint( Input.UV_InstanceIndex.z + 0.5 ) );
					clip( PdxTex2D( TextureIndex3, Input.UV_InstanceIndex.xy * SailDamageTiling ).r - SailUserData._Damage );
				#endif
			}
		]]
	}

	MainCode PS_alphablend_shadow
	{
		Input = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
				ApplyCompanyClipping( Input.UV_InstanceIndex.z );
				float Alpha = PdxTex2D( PDXMESH_AlphaBlendShadowMap, Input.UV_InstanceIndex.xy ).a;
				float TextureAlpha = PdxTex2D( DiffuseMap, Input.UV_InstanceIndex.xy ).a;
				Alpha *= TextureAlpha;
				#ifdef PDXMESH_USE_DITHERED_OPACITY
					float Opacity = PdxMeshGetOpacity( uint( Input.UV_InstanceIndex.z + 0.5 ) ); // +0.5 to "round", it seems floating point errors can sneak in when interpolating
					PdxMeshApplyDitheredOpacity( Opacity, Input.Position.xy );
				#endif
				clip( Alpha - 0.1 );
			}
		]]
	}

	MainCode PS_mapobject_shadow
	{
		Input = "VS_OUTPUT_MAPOBJECT_SHADOW"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
				ApplyCompanyClipping( Input.Index24_Packed1_Opacity6_Sign1 );
				ApplyDither( Input );

				float Alpha = PdxTex2D( DiffuseMap, Input.UV ).a;
				clip( Alpha - 0.1 );
			}
		]]
	}

	MainCode PS_mapobject_alphablend_shadow
	{
		Input = "VS_OUTPUT_MAPOBJECT_SHADOW"
		Output = "void"
		Code
		[[
			#ifndef PDXMESH_AlphaBlendShadowMap
				#define PDXMESH_AlphaBlendShadowMap DiffuseMap
			#endif
			PDX_MAIN
			{
				ApplyCompanyClipping( Input.Index24_Packed1_Opacity6_Sign1 );
				ApplyDither( Input );

				float Alpha = PdxTex2D( PDXMESH_AlphaBlendShadowMap, Input.UV ).a;
				float TextureAlpha = PdxTex2D( DiffuseMap, Input.UV ).a;
				Alpha *= TextureAlpha;
				clip( Alpha - 0.1 );
			}
		]]
	}
}


BlendState BlendState
{
	BlendEnable = no
}
BlendState alpha_blend
{
	BlendEnable = yes
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
}
BlendState alpha_to_coverage
{
	BlendEnable = no
	SourceBlend = "SRC_ALPHA"
	DestBlend = "INV_SRC_ALPHA"
	AlphaToCoverage = yes
}

DepthStencilState DepthStencilStateAlphaBlend
{
	DepthEnable = yes
	DepthWriteEnable = no
}

RasterizerState RasterizerState
{
	DepthBias = 0
	SlopeScaleDepthBias = 0
}
RasterizerState RasterizerStateTwoSided
{
	DepthBias = 0
	SlopeScaleDepthBias = 0
	CullMode = "none"
}
RasterizerState ShadowRasterizerState
{
	DepthBias = 0
	SlopeScaleDepthBias = 2
}
RasterizerState ShadowRasterizerStateTwoSided
{
	DepthBias = 0
	SlopeScaleDepthBias = 2
	CullMode = "none"
}
RasterizerState FlatmapRasterizerState
{
	DepthBias = -500
	SlopeScaleDepthBias = -7
}

# Standard
Effect standard
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
}
Effect standardShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_standard_shadow"
	RasterizerState = ShadowRasterizerState
}
Effect standard_twosided
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	RasterizerState = RasterizerStateTwoSided
	Defines = { "TWO_SIDED" }
}
Effect standard_twosidedShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_standard_shadow"
	RasterizerState = ShadowRasterizerStateTwoSided
	Defines = { "TWO_SIDED" }
}

# Standard + alpha blend
Effect standard_alpha_blend
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	BlendState = "alpha_blend"
	DepthStencilState = "DepthStencilStateAlphaBlend"
}
Effect standard_alpha_blendShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_alphablend_shadow"
	RasterizerState = ShadowRasterizerState
}
Effect standard_alpha_blend_twosided
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	RasterizerState = RasterizerStateTwoSided
	BlendState = "alpha_blend"
	DepthStencilState = "DepthStencilStateAlphaBlend"
	Defines = { "TWO_SIDED" }
}
Effect standard_alpha_blend_twosidedShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_alphablend_shadow"
	RasterizerState = ShadowRasterizerStateTwoSided
	Defines = { "TWO_SIDED" }
}


# Standard + a2c
Effect standard_alpha_to_coverage
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	BlendState = "alpha_to_coverage"
	Defines = { "ALPHA_TO_COVERAGE" }
}
Effect standard_alpha_to_coverageShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_alphablend_shadow"
	RasterizerState = ShadowRasterizerState
	Defines = { "ALPHA_TO_COVERAGE" }
}
Effect standard_alpha_to_coverage_twosided
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	RasterizerState = RasterizerStateTwoSided
	BlendState = "alpha_to_coverage"
	Defines = { "ALPHA_TO_COVERAGE" "TWO_SIDED" }
}
Effect standard_alpha_to_coverage_twosidedShadow
{
	VertexShader = "VS_standard_shadow"
	PixelShader = "PS_alphablend_shadow"
	RasterizerState = RasterizerStateTwoSided
	RasterizerState = ShadowRasterizerState
	Defines = { "ALPHA_TO_COVERAGE" "TWO_SIDED" }
}

# Flag animation
Effect standard_flag_basic
{
	VertexShader = "VS_sine_animation"
	PixelShader = "PS_standard"
}
Effect standard_flag_basicShadow
{
	VertexShader = "VS_sine_animation_shadow"
	PixelShader = "PS_standard_shadow"
	RasterizerState = ShadowRasterizerState
}
Effect standard_flag_revolution
{
	VertexShader = "VS_sine_animation"
	PixelShader = "PS_standard"

	Defines = { "REVOLUTIONFLAG" }
}
Effect standard_flag_revolutionShadow
{
	VertexShader = "VS_sine_animation_shadow"
	PixelShader = "PS_standard_shadow"
	RasterizerState = ShadowRasterizerState
}

# Extra
Effect material_test
{
	VertexShader = "VS_standard"
	PixelShader = "PS_standard"
	Defines = { "NORMAL_UV_SET Input.UV1" "DIFFUSE_UV_SET Input.UV1" }
}


############################
# Map object shaders

# Standard
Effect standard_mapobject
{
	VertexShader = "VS_mapobject"
	PixelShader = "PS_standard"
	Defines = { "STATIC_MAP_MESH" }
}
Effect standardShadow_mapobject
{
	VertexShader = "VS_jomini_mapobject_shadow"
	PixelShader = "PS_mapobject_shadow"
	RasterizerState = ShadowRasterizerState
}

# Standard + alpha blend
Effect standard_alpha_blend_mapobject
{
	VertexShader = "VS_mapobject"
	PixelShader = "PS_standard"
	BlendState = "alpha_blend"
	DepthStencilState = "DepthStencilStateAlphaBlend"
	Defines = { "STATIC_MAP_MESH" }
}
Effect standard_alpha_blendShadow_mapobject
{
	VertexShader = "VS_jomini_mapobject_shadow"
	PixelShader = "PS_mapobject_alphablend_shadow"
	RasterizerState = ShadowRasterizerState
}

# Standard + a2c
Effect standard_alpha_to_coverage_mapobject
{
	VertexShader = "VS_mapobject"
	PixelShader = "PS_standard"
	BlendState = "alpha_to_coverage"
	Defines = { "ALPHA_TO_COVERAGE" "STATIC_MAP_MESH" }
}
Effect standard_alpha_to_coverageShadow_mapobject
{
	VertexShader = "VS_jomini_mapobject_shadow"
	PixelShader = "PS_mapobject_alphablend_shadow"
	RasterizerState = ShadowRasterizerState
	Defines = { "ALPHA_TO_COVERAGE" }
}

# Flag animation
Effect standard_flag_basic_mapobject
{
	VertexShader = "VS_sine_animation_mapobject"
	PixelShader = "PS_standard"
}
Effect standard_flag_basicShadow_mapobject
{
	VertexShader = "VS_sine_animation_shadow_mapobject"
	PixelShader = "PS_mapobject_shadow"
	RasterizerState = ShadowRasterizerState
}
Effect standard_flag_revolution_mapobject
{
	VertexShader = "VS_sine_animation_mapobject"
	PixelShader = "PS_standard"

	Defines = { "REVOLUTIONFLAG" }
}
Effect standard_flag_revolutionShadow_mapobject
{
	VertexShader = "VS_sine_animation_shadow_mapobject"
	PixelShader = "PS_mapobject_shadow"
	RasterizerState = ShadowRasterizerState
}

# Special flatmap unit
Effect flatmap_unit
{
	VertexShader = "VS_standard"
	PixelShader = "PS_flatmap_unit"

	BlendState = "alpha_blend"
	DepthStencilState = "DepthStencilStateAlphaBlend"
}