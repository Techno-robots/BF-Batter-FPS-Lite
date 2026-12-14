Includes = {
	"sharedconstants.fxh"
	"seasons_coverage.fxh"
}

PixelShader =
{
	Code
	[[
		//////////////////////////////////////////////////
		//////// Season consumers ///////////////////////////
		//////////////////////////////////////////////////
		void ApplySeasonsSurfaceSnow( inout float4 Diffuse, inout float4 Properties, float3 SnowColor, float SnowMask, float FrostMask )
		{
			Diffuse.rgb = lerp( Diffuse.rgb, SeasonFrostRime( Diffuse.rgb ), FrostMask );
			Diffuse.rgb = lerp( Diffuse.rgb, SnowColor, SnowMask );
			Properties.g = lerp( Properties.g, SEASONS_SNOW_SPECULAR, SnowMask );
			Properties.b = lerp( Properties.b, 0.0, SnowMask );
			Properties.a = lerp( Properties.a, SEASONS_SNOW_ROUGHNESS, SnowMask );
		}

		void SeasonApplySeasonMaterial( inout float4 Diffuse, inout float3 Normal, inout float4 Properties, float2 DetailUV, float TextureIndex, float Amount, float Weight, float BlendContrast, float Placement )
		{
			float4 SeasonDiffuse = PdxTex2D( DetailTextures, float3( DetailUV, TextureIndex ) );
			float3 SeasonNormal = UnpackRRxGNormal( PdxTex2D( NormalTextures, float3( DetailUV, TextureIndex ) ) ).xyz;
			float4 SeasonProperties = PdxTex2D( MaterialTextures, float3( DetailUV, TextureIndex ) );

			float TerrainHeight = lerp( 0.0, Diffuse.a, 1.0 - Weight );
			float SeasonHeight = lerp( 1.0, SeasonDiffuse.a, Weight );
			float2 BlendFactors = CalcHeightBlendFactors( float2( TerrainHeight, SeasonHeight ), float2( 1.0 - Amount, Amount ), _DetailBlendRange * BlendContrast );
			float Blend = BlendFactors.y * saturate( Placement );
			Diffuse.rgb = lerp( Diffuse.rgb, SeasonDiffuse.rgb, Blend );
			Normal = lerp( Normal, SeasonNormal, Blend );
			Properties = lerp( Properties, SeasonProperties, Blend );
		}

		void ApplySeasonsTerrain( inout float4 Diffuse, inout float3 Normal, inout float4 Properties, float3 WorldSpacePos, float3 TerrainNormal, float4 DetailIndices, float4 DetailBlendFactors, float HarvestSuppression )
		{
			if ( _SeasonsStrength <= 0.0 )
			{
				return;
			}

			float2 MapCoords = WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
			float Coverage;
			float Frost;
			float FallSupport;
			float SpringSupport;
			float SnowLineNoise;
			SeasonCalcSnowAndFrost( MapCoords, WorldSpacePos, Coverage, Frost, FallSupport, SpringSupport, SnowLineNoise );

			Coverage *= HarvestSuppression;
			Frost *= HarvestSuppression;
			FallSupport *= HarvestSuppression;
			SpringSupport *= HarvestSuppression;

			if ( _SeasonDebugShowSnowMask > 0.0 )
			{
				Diffuse.rgb = vec3( Coverage );
				Properties = float4( 0.0, 0.0, 0.0, 1.0 );
				return;
			}

			if ( Coverage > 0.0 || Frost > 0.0 )
			{
				float SlopeNoise = 0.0;
				if ( _SeasonSnowSlopeNoiseAmplitude > 0.0 )
				{
					float SlopeNoiseTiles = SeasonNoiseTiles( _SeasonSnowSlopeNoiseScale );
					float2 SlopeNoiseUV = SeasonNoiseBaseUV( MapCoords ) * SlopeNoiseTiles;
					SlopeNoise = SeasonFractalNoise( SlopeNoiseUV, SlopeNoiseTiles, 2.0, 0.5 ) * _SeasonSnowSlopeNoiseAmplitude;
				}
				float Slope = SeasonRemapWindow( dot( TerrainNormal, float3( 0.0, 1.0, 0.0 ) ) + SlopeNoise, _SeasonSnowSlopeMin, _SeasonSnowSlopeMax );
				Coverage *= Slope;
				float FrostStrength = Frost * Slope;

				if ( Coverage > 0.0 || FrostStrength > 0.0 )
				{
					float2 DetailUV = CalcDetailUV( WorldSpacePos.xz );
					float4 SnowDiffuse = PdxTex2D( DetailTextures, float3( DetailUV, _SeasonSnowTextureIndex ) );
					float3 SnowNormal = UnpackRRxGNormal( PdxTex2D( NormalTextures, float3( DetailUV, _SeasonSnowTextureIndex ) ) ).xyz;
					float4 SnowProperties = PdxTex2D( MaterialTextures, float3( DetailUV, _SeasonSnowTextureIndex ) );

					if ( FrostStrength > 0.0 )
					{
						float3 FrostColor = lerp( SnowDiffuse.rgb, SeasonFrostColor(), _SeasonFrostTextureTint );

						float FrostTerrainHeight = lerp( 0.0, Diffuse.a, 1.0 - _SeasonFrostTextureWeight );
						float FrostHeight = lerp( 1.0, SnowDiffuse.a, _SeasonFrostTextureWeight );
						float2 FrostBlend = CalcHeightBlendFactors( float2( FrostTerrainHeight, FrostHeight ), float2( 1.0 - FrostStrength, FrostStrength ), _DetailBlendRange * _SeasonFrostBlendContrast );

						float FrostAmount = FrostBlend.y * _SeasonFrostOpacity * _SeasonsStrength;
						Diffuse.rgb = lerp( Diffuse.rgb, FrostColor, FrostAmount );
						Normal = lerp( Normal, SnowNormal, FrostAmount * _SeasonFrostAffectNormals );
						Properties = lerp( Properties, SnowProperties, FrostAmount );
					}

					if ( Coverage > 0.0 )
					{
						float TerrainHeight = lerp( 0.0, Diffuse.a, 1.0 - _SeasonSnowTextureWeight );
						float SnowHeight = lerp( 1.0, SnowDiffuse.a, _SeasonSnowTextureWeight );
						float2 BlendFactors = CalcHeightBlendFactors( float2( TerrainHeight, SnowHeight ), float2( 1.0 - Coverage, Coverage ), _DetailBlendRange * _SeasonSnowBlendContrast );

						float SnowAmount = BlendFactors.y * _SeasonsStrength;
						Diffuse.rgb = lerp( Diffuse.rgb, SnowDiffuse.rgb, SnowAmount );
						Normal = lerp( Normal, SnowNormal, SnowAmount );
						Properties = lerp( Properties, SnowProperties, SnowAmount );

						Coverage = SnowAmount;
					}
				}
			}

			float Exposed = ( 1.0 - Coverage ) * SeasonTemperateMask( MapCoords.y ) * SeasonMaterialFilter( DetailIndices, DetailBlendFactors ) * _SeasonsStrength;
			float Fall = SeasonFallAt( MapCoords.y ) * FallSupport * Exposed;
			float Spring = SeasonSpringAt( MapCoords.y ) * SpringSupport * Exposed;
			Diffuse.rgb = lerp( Diffuse.rgb, Overlay( Diffuse.rgb, SEASONS_FALL_COLOR ), Fall * SEASONS_TERRAIN_FALL_TINT );
			Diffuse.rgb = lerp( Diffuse.rgb, Overlay( Diffuse.rgb, SEASONS_SPRING_COLOR ), Spring * SEASONS_TERRAIN_SPRING_TINT );

			float2 SeasonDetailUV = CalcDetailUV( WorldSpacePos.xz );

			float2 PlacementMask = float2( 1.0, 1.0 );
			if ( ( Fall > 0.0 && _SeasonFallMaskInfluence > 0.0 ) || ( Spring > 0.0 && _SeasonSpringMaskInfluence > 0.0 ) || _SeasonDebugShowPlacementMask > 0.0 )
			{
				PlacementMask = SeasonPlacementMaskAt( MapCoords );
			}

			if ( _SeasonDebugShowPlacementMask > 0.0 )
			{
				Diffuse.rgb = float3( PlacementMask.r, PlacementMask.g, 0.0 );
				Properties = float4( 0.0, 0.0, 0.0, 1.0 );
				return;
			}

			float FallMaterial = Fall * _SeasonFallTextureStrength;
			if ( _SeasonFallPatchStrength > 0.0 && FallMaterial > 0.0 )
			{
				float FallPatch = SeasonTerrainNoiseAt( MapCoords ).b;
				FallMaterial = saturate( FallMaterial - FallPatch * _SeasonFallPatchStrength );
			}
			float FallPlacement = lerp( 1.0, SeasonRemapWindow( PlacementMask.r, 0.0, _SeasonFallMaskFullAt ), _SeasonFallMaskInfluence );
			if ( FallMaterial > 0.0 && FallPlacement > 0.0 )
			{
				SeasonApplySeasonMaterial( Diffuse, Normal, Properties, SeasonDetailUV, _SeasonFallTextureIndex, FallMaterial, _SeasonFallTextureWeight, _SeasonFallBlendContrast, FallPlacement );
			}

			float SpringMaterial = Spring * _SeasonSpringTextureStrength;
			if ( _SeasonSpringPatchStrength > 0.0 && SpringMaterial > 0.0 )
			{
				float SpringPatch = SeasonTerrainNoiseAt( MapCoords ).a;
				SpringMaterial = saturate( SpringMaterial - SpringPatch * _SeasonSpringPatchStrength );
			}
			float SpringPlacement = lerp( 1.0, SeasonRemapWindow( PlacementMask.g, 0.0, _SeasonSpringMaskFullAt ), _SeasonSpringMaskInfluence );
			if ( SpringMaterial > 0.0 && SpringPlacement > 0.0 )
			{
				SeasonApplySeasonMaterial( Diffuse, Normal, Properties, SeasonDetailUV, _SeasonSpringTextureIndex, SpringMaterial, _SeasonSpringTextureWeight, _SeasonSpringBlendContrast, SpringPlacement );
			}
		}

		// Photoshop's Color blend mode as the PDF/W3C compositing spec defines it: the tint's hue and saturation carried to the base's luminosity by an
		// additive shift, then clipped back into gamut along the luminosity axis so the hue survives at both ends.
		float3 SeasonClipColor( float3 Color )
		{
			float Lum = SeasonLuminance( Color );
			float Low = min( Color.r, min( Color.g, Color.b ) );
			float High = max( Color.r, max( Color.g, Color.b ) );
			float LowScale = Low < 0.0 ? Lum / max( Lum - Low, 0.0001 ) : 1.0;
			float HighScale = High > 1.0 ? ( 1.0 - Lum ) / max( High - Lum, 0.0001 ) : 1.0;
			return Lum + ( Color - Lum ) * min( LowScale, HighScale );
		}

		float3 SeasonColorize( float3 Base, float3 Color, float Brightness )
		{
			float TargetLum = saturate( SeasonLuminance( Base ) * Brightness );
			return SeasonClipColor( Color + ( TargetLum - SeasonLuminance( Color ) ) );
		}

		void SeasonApplyFrostTint( inout float3 Color, float Frost, float SnowCoverage, float Brighten )
		{
			float Yield = _SeasonFrostDecalSnowFalloff > 0.0 ? pow( 1.0 - saturate( SnowCoverage ), _SeasonFrostDecalSnowFalloff ) : 1.0;
			float Band = SeasonRemapWindow( Frost, _SeasonFrostDecalStart, _SeasonFrostDecalFull ) * Yield;
			float Amount = saturate( Band * _SeasonFrostDecalTint * _SeasonsStrength );

			float3 Frosted = SeasonFrostColor();
			float TargetLum = saturate( SeasonLuminance( Color ) * Brighten );
			Frosted = SeasonClipColor( Frosted * ( TargetLum / max( SeasonLuminance( Frosted ), 0.0001 ) ) );
			Color = lerp( Color, Frosted, Amount );
		}

		// The foliage properties texture carries two season masks: red = takes the autumn and spring colours, blue = catches snow and rime. White applies, black leaves them untouched.
		void ApplySeasonsTree( inout float4 Diffuse, inout float4 Properties, float3 WorldNormal, float3 WorldSpacePos, float2 MapCoords, float InstanceSeed )
		{
			if ( _SeasonsStrength <= 0.0 )
			{
				return;
			}

			float SeasonColorMask = Properties.r;
			float SnowCatchMask = Properties.b;
			float ZoomFade = 1.0 - smoothstep( _SeasonTreeTintFadeMin, max( _SeasonTreeTintFadeMax, _SeasonTreeTintFadeMin + 0.001 ), CameraPosition.y );
			bool NeedTreeColor = SeasonColorMask > 0.0 && ZoomFade > 0.0;
			if ( SnowCatchMask <= 0.0 && !NeedTreeColor )
			{
				return;
			}

			float SnowCoverage;
			float Frost;
			float FallSupport;
			float SpringSupport;
			float SnowLineNoise;
			SeasonCalcSnowAndFrostCore( MapCoords, WorldSpacePos, false, NeedTreeColor, SnowCoverage, Frost, FallSupport, SpringSupport, SnowLineNoise );
			float UpFace = SnowCatchMask > 0.0 && ( SnowCoverage > 0.0 || Frost > 0.0 ) ? SeasonRemapWindow( WorldNormal.y, _SeasonTreeSnowUpMin, _SeasonTreeSnowUpMax ) : 0.0;
			float SnowMask = SnowCoverage * UpFace * SnowCatchMask * _SeasonsStrength;

			float3 SnowColor = float3( _SeasonTreeSnowColorRed, _SeasonTreeSnowColorGreen, _SeasonTreeSnowColorBlue );

			float Exposed = ( 1.0 - SnowMask ) * SeasonTemperateMask( MapCoords.y ) * SeasonColorMask * ZoomFade * _SeasonsStrength;
			float Spring = SeasonSpringAt( MapCoords.y ) * SpringSupport * Exposed;

			// Trees turn on the calendar, not on the cold field: its line retracts a full map height per season, so that band crosses one place in a week and
			// turns every tree together. The run from 1 July is monotonic through New Year, so a turned canopy can hold the winter colour straight across it.
			float FallCycle = SeasonFallCycleAt( MapCoords.y );
			float HeightLead = smoothstep( SEASONS_SNOW_HEIGHT_MIN, SEASONS_SNOW_HEIGHT_MAX, GetHeight( WorldSpacePos.xz ) ) * SEASONS_TREE_HEIGHT_LEAD;
			float TurnStart = SEASONS_TREE_TURN_FIRST_START + ( SEASONS_TREE_TURN_LAST_START - SEASONS_TREE_TURN_FIRST_START ) * _SeasonTreeFallVariation * InstanceSeed - HeightLead;
			float TurnLength = max( SEASONS_TREE_TURN_LENGTH * _SeasonTreeFallTurnLength, 0.0001 );
			float FallTurn = saturate( ( FallCycle - TurnStart ) / TurnLength );
			float WinterBlend = saturate( ( FallCycle - SEASONS_TREE_WINTER_START ) / max( SEASONS_TREE_WINTER_LENGTH, 0.0001 ) );
			float Retire = 1.0 - saturate( ( FallCycle - SEASONS_TREE_WINTER_END ) / max( SEASONS_TREE_WINTER_FADE, 0.0001 ) );
			float FallPresence = _SeasonFoliageEnabled * Exposed * Retire;

			// Zero before a tree's own date, from spring to midsummer, above the fade height, in the tropics and with foliage effects off; the branch is uniform per tree.
			if ( FallPresence > 0.0 && FallTurn > 0.0 )
			{
				// Variation also picks how far along the ramp a tree stops, so the ramp's early and late colours stand together; the ramp alpha at the
				// tree's own progress is the blend weight, and the winter colour is where that turned colour ends up.
				float PeakSeed = frac( InstanceSeed * 29.0 );
				float PeakPosition = 1.0 - _SeasonTreeFallVariation * PeakSeed;
				float3 FallColor = PdxTex2DLod0( SeasonTreeAutumnRampTexture, float2( FallTurn * PeakPosition, 0.5 ) ).rgb;
				float FallWeight = PdxTex2DLod0( SeasonTreeAutumnRampTexture, float2( FallTurn, 0.5 ) ).a;
				float3 SeasonColor = lerp( FallColor, SEASONS_WINTER_TREE_COLOR, WinterBlend );
				float Brightness = lerp( _SeasonTreeFallBrightness, SEASONS_WINTER_TREE_BRIGHTNESS, WinterBlend );
				float3 FallTinted = SeasonColorize( Diffuse.rgb, SeasonColor, Brightness );
				Diffuse.rgb = lerp( Diffuse.rgb, FallTinted, FallWeight * FallPresence * _SeasonTreeFallStrength );
				Diffuse.a *= 1.0 - SEASONS_FALL_LEAF_THINNING * FallTurn * FallPresence;
			}
			Diffuse.rgb = lerp( Diffuse.rgb, Overlay( Diffuse.rgb, SEASONS_SPRING_COLOR ), Spring * SEASONS_SPRING_TREE_TINT );

			float FrostMask = Frost * _SeasonFrostOpacity * UpFace * SnowCatchMask * _SeasonsStrength;
			if ( SnowMask > 0.0 || FrostMask > 0.0 )
			{
				ApplySeasonsSurfaceSnow( Diffuse, Properties, SnowColor, SnowMask, FrostMask );
			}
		}

		void ApplySeasonsRoad( inout float4 Diffuse, float3 WorldSpacePos )
		{
			if ( _SeasonsStrength <= 0.0 )
			{
				return;
			}

			float2 MapCoords = WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
			float Coverage;
			float Frost;
			float FallSupport;
			float SpringSupport;
			float SnowLineNoise;
			SeasonCalcSnowAndFrostCore( MapCoords, WorldSpacePos, false, false, Coverage, Frost, FallSupport, SpringSupport, SnowLineNoise );
			if ( Coverage <= 0.0 && Frost <= 0.0 )
			{
				return;
			}
			SeasonApplyFrostTint( Diffuse.rgb, Frost, Coverage, _SeasonFrostDecalBrighten );
			SeasonApplySnowTint( Diffuse.rgb, Coverage * _SeasonsStrength );
		}

		void ApplySeasonsDecal( inout float4 Diffuse, float3 WorldSpacePos )
		{
			if ( _SeasonsStrength <= 0.0 || ( _SeasonSnowDecalHide <= 0.0 && _SeasonFrostDecalTint <= 0.0 ) )
			{
				return;
			}

			float2 MapCoords = WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
			float Coverage;
			float Frost;
			float FallSupport;
			float SpringSupport;
			float SnowLineNoise;
			SeasonCalcSnowAndFrostCore( MapCoords, WorldSpacePos, false, false, Coverage, Frost, FallSupport, SpringSupport, SnowLineNoise );
			if ( Coverage <= 0.0 && Frost <= 0.0 )
			{
				return;
			}
			SeasonApplyFrostTint( Diffuse.rgb, Frost, Coverage, _SeasonFrostDecalBrighten );
			Diffuse.a *= 1.0 - saturate( Coverage * _SeasonSnowDecalHide * _SeasonsStrength );
		}

		void ApplySeasonsMesh( inout float4 Diffuse, inout float4 Properties, float3 WorldNormal, float3 WorldSpacePos, float2 MapCoords, float RoadSurface )
		{
			if ( _SeasonsStrength <= 0.0 )
			{
				return;
			}

			float Coverage;
			float Frost;
			float FallSupport;
			float SpringSupport;
			float SnowLineNoise;
			SeasonCalcSnowAndFrostCore( MapCoords, WorldSpacePos, false, false, Coverage, Frost, FallSupport, SpringSupport, SnowLineNoise );

			if ( _SeasonDebugShowSnowMask > 0.0 )
			{
				Diffuse.rgb = vec3( Coverage );
				Properties = float4( 0.0, 0.0, 0.0, 1.0 );
				return;
			}

			if ( Coverage <= 0.0 && Frost <= 0.0 )
			{
				return;
			}

			RoadSurface = saturate( RoadSurface );

			float RoadCoverage = Coverage;

			float EdgeBand = 0.5 / max( _SeasonBuildingSnowEdgeContrast, 0.0001 );
			Coverage = RemapClamped( Coverage, 0.5 - EdgeBand, 0.5 + EdgeBand, 0.0, 1.0 );

			float Up = SeasonRemapWindow( WorldNormal.y, _SeasonBuildingSnowUpMin, _SeasonBuildingSnowUpMax );
			float Settles = Up * ( 1.0 - RoadSurface );
			float SnowMask = Coverage * Settles * _SeasonsStrength;

			float3 SnowColor = float3( _SeasonBuildingSnowColorRed, _SeasonBuildingSnowColorGreen, _SeasonBuildingSnowColorBlue );

			float3 Untouched = Diffuse.rgb;

			ApplySeasonsSurfaceSnow( Diffuse, Properties, SnowColor, SnowMask, Frost * _SeasonFrostOpacity * Settles * _SeasonsStrength );

			if ( RoadSurface > 0.0 )
			{
				float3 Travelled = Untouched;
				SeasonApplyFrostTint( Travelled, Frost, RoadCoverage, _SeasonRoadSurfaceBrighten );
				SeasonApplySnowTint( Travelled, RoadCoverage * _SeasonsStrength );
				Diffuse.rgb = lerp( Diffuse.rgb, Travelled, RoadSurface );
			}
		}
	]]
}
