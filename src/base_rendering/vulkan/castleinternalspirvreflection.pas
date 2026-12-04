{
  Copyright 2026-2026 Michalis Kamburelis and Castle Game Engine developers.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.txt,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Pure Object Pascal SPIR-V binary header & instruction stream inspector.
  Reflects descriptor set bindings, stage inputs/outputs, and push-constant
  block sizes directly from binary .spv modules with zero C/C++ dependencies. }
unit CastleInternalSPIRVReflection;

{$I castleconf.inc}

interface

uses
  SysUtils, CastleInternalRHI;

const
  SPIRV_MAGIC_NUMBER: UInt32      = $07230203;
  SPIRV_MAGIC_BYTESWAPPED: UInt32 = $03022307;

type
  { Raw byte array holding 32-bit aligned SPIR-V words }
  TSPIRVBytecode = TBytes;

  { Reflected descriptor binding extracted from a SPIR-V binary module }
  TSPIRVReflectedBinding = record
    SetIndex: Cardinal;
    Binding: Cardinal;
    DescriptorType: TRHIDescriptorType;
    { Array element count (1 for scalar descriptor, >1 for OpTypeArray, 0 for OpTypeRuntimeArray) }
    Count: Cardinal;
    { Struct size in bytes for Uniform/Storage buffer blocks; 0 for opaque image/sampler bindings }
    BlockSize: Cardinal;
    Name: String;
  end;
  TSPIRVReflectedBindingArray = array of TSPIRVReflectedBinding;

  { Reflected stage input/output attribute extracted from a SPIR-V binary module }
  TSPIRVReflectedStageIO = record
    Location: Cardinal;
    IsOutput: Boolean;
    ComponentCount: Cardinal;
    Name: String;
  end;
  TSPIRVReflectedStageIOArray = array of TSPIRVReflectedStageIO;

  { Complete pure-Pascal reflection metadata extracted from a pre-compiled SPIR-V binary }
  TSPIRVReflectionInfo = record
    IsValid: Boolean;
    ByteSwapped: Boolean;
    VersionMajor: Byte;
    VersionMinor: Byte;
    GeneratorMagic: Cardinal;
    Bound: Cardinal;
    Stage: TRHIShaderStage;
    EntryPointName: String;
    Bindings: TSPIRVReflectedBindingArray;
    StageIO: TSPIRVReflectedStageIOArray;
    HasPushConstants: Boolean;
    PushConstantOffset: Cardinal;
    PushConstantSize: Cardinal;
    PushConstantName: String;

    function FindBinding(const ASetIndex, ABinding: Cardinal;
      out AFound: TSPIRVReflectedBinding): Boolean;
    function FindStageInput(const ALocation: Cardinal;
      out AFound: TSPIRVReflectedStageIO): Boolean;
    function FindStageOutput(const ALocation: Cardinal;
      out AFound: TSPIRVReflectedStageIO): Boolean;
  end;

{ Pure Pascal SPIR-V binary header & instruction stream inspector.
  Works with zero external C/C++ dependencies (does not require libshaderc),
  allowing pre-compiled .spv shaders to be reflected and validated on any platform. }
function InspectSPIRVBytecode(const AData: Pointer; const ASizeInBytes: PtrUInt;
  out AInfo: TSPIRVReflectionInfo): Boolean; overload;
function InspectSPIRVBytecode(const ABytecode: TSPIRVBytecode;
  out AInfo: TSPIRVReflectionInfo): Boolean; overload;

{ Validates that all descriptor bindings referenced in the reflected SPIR-V module
  for ASetIndex match the expected RHI descriptor set layout bindings.
  Returns True if valid; returns False and populates ADiagnosticMessage on mismatch. }
function ValidateSPIRVDescriptorBindings(const AInfo: TSPIRVReflectionInfo;
  const ASetIndex: Cardinal;
  const AExpectedBindings: array of TRHIDescriptorBindingDesc;
  out ADiagnosticMessage: String): Boolean;

implementation

const
  SPIRV_HEADER_WORD_COUNT = 5;
  SPIRV_MAX_TRACKED_IDS   = 262144;

  { SPIR-V Opcodes }
  SpvOpName            = 5;
  SpvOpEntryPoint      = 15;
  SpvOpTypeBool        = 20;
  SpvOpTypeInt         = 21;
  SpvOpTypeFloat       = 22;
  SpvOpTypeVector      = 23;
  SpvOpTypeMatrix      = 24;
  SpvOpTypeImage       = 25;
  SpvOpTypeSampler     = 26;
  SpvOpTypeSampledImage = 27;
  SpvOpTypeArray       = 28;
  SpvOpTypeRuntimeArray = 29;
  SpvOpTypeStruct      = 30;
  SpvOpTypePointer     = 32;
  SpvOpConstant        = 43;
  SpvOpVariable        = 59;
  SpvOpDecorate        = 71;
  SpvOpMemberDecorate  = 72;
  SpvOpTypeAccelerationStructureKHR = 5341;

  { SPIR-V ExecutionModel }
  SpvExecutionModelVertex           = 0;
  SpvExecutionModelGeometry         = 3;
  SpvExecutionModelFragment         = 4;
  SpvExecutionModelGLCompute        = 5;
  SpvExecutionModelRayGenerationKHR = 5313;
  SpvExecutionModelIntersectionKHR  = 5314;
  SpvExecutionModelAnyHitKHR        = 5315;
  SpvExecutionModelClosestHitKHR    = 5316;
  SpvExecutionModelMissKHR          = 5317;
  SpvExecutionModelCallableKHR      = 5318;
  SpvExecutionModelTaskEXT          = 5364;
  SpvExecutionModelMeshEXT          = 5365;

  { SPIR-V StorageClass }
  SpvStorageClassUniformConstant = 0;
  SpvStorageClassInput           = 1;
  SpvStorageClassUniform         = 2;
  SpvStorageClassOutput          = 3;
  SpvStorageClassPushConstant    = 9;
  SpvStorageClassStorageBuffer   = 12;

  { SPIR-V Decorations }
  SpvDecorationBlock         = 2;
  SpvDecorationBufferBlock   = 3;
  SpvDecorationBuiltIn       = 11;
  SpvDecorationLocation      = 30;
  SpvDecorationBinding       = 33;
  SpvDecorationDescriptorSet = 34;
  SpvDecorationOffset        = 35;

type
  TSPIRVTypeKind = (
    stkNone,
    stkBool,
    stkInt,
    stkFloat,
    stkVector,
    stkMatrix,
    stkImage,
    stkSampler,
    stkSampledImage,
    stkArray,
    stkRuntimeArray,
    stkStruct,
    stkPointer,
    stkAccelerationStructure
  );

  TSPIRVIdInfo = record
    Name: String;
    TypeKind: TSPIRVTypeKind;
    BitWidth: Cardinal;
    ComponentCount: Cardinal;
    ElementTypeId: Cardinal;
    ArrayLengthId: Cardinal;
    StorageClass: Cardinal;
    ImageDim: Cardinal;
    ImageSampled: Cardinal;
    ConstValue: Cardinal;
    HasConstValue: Boolean;
    HasDescriptorSet: Boolean;
    DescriptorSet: Cardinal;
    HasBinding: Boolean;
    Binding: Cardinal;
    HasLocation: Boolean;
    Location: Cardinal;
    IsBlock: Boolean;
    IsBufferBlock: Boolean;
    IsBuiltIn: Boolean;
    StructMemberTypeIds: array of Cardinal;
    StructMemberOffsets: array of Cardinal;
    StructMemberHasOffset: array of Boolean;
    IsVariable: Boolean;
    VarTypeId: Cardinal;
  end;

  TSPIRVIdInfoArray = array of TSPIRVIdInfo;

{ Explicit field zero-initializers (required for FPC 3.2.0 where Default(TManagedRecord)
  and SetLength leave primitive fields of managed records uninitialized). }

procedure ClearSPIRVReflectedBinding(out ABinding: TSPIRVReflectedBinding);
begin
  ABinding.SetIndex := 0;
  ABinding.Binding := 0;
  ABinding.DescriptorType := dtUniformBuffer;
  ABinding.Count := 0;
  ABinding.BlockSize := 0;
  ABinding.Name := '';
end;

procedure ClearSPIRVReflectedStageIO(out AIO: TSPIRVReflectedStageIO);
begin
  AIO.Location := 0;
  AIO.IsOutput := False;
  AIO.ComponentCount := 0;
  AIO.Name := '';
end;

procedure ClearSPIRVReflectionInfo(out AInfo: TSPIRVReflectionInfo);
begin
  AInfo.IsValid := False;
  AInfo.ByteSwapped := False;
  AInfo.VersionMajor := 0;
  AInfo.VersionMinor := 0;
  AInfo.GeneratorMagic := 0;
  AInfo.Bound := 0;
  AInfo.Stage := ssVertex;
  AInfo.EntryPointName := '';
  AInfo.Bindings := nil;
  AInfo.StageIO := nil;
  AInfo.HasPushConstants := False;
  AInfo.PushConstantOffset := 0;
  AInfo.PushConstantSize := 0;
  AInfo.PushConstantName := '';
end;

procedure ClearSPIRVIdInfo(out AId: TSPIRVIdInfo);
begin
  AId.Name := '';
  AId.TypeKind := stkNone;
  AId.BitWidth := 0;
  AId.ComponentCount := 0;
  AId.ElementTypeId := 0;
  AId.ArrayLengthId := 0;
  AId.StorageClass := 0;
  AId.ImageDim := 0;
  AId.ImageSampled := 0;
  AId.ConstValue := 0;
  AId.HasConstValue := False;
  AId.HasDescriptorSet := False;
  AId.DescriptorSet := 0;
  AId.HasBinding := False;
  AId.Binding := 0;
  AId.HasLocation := False;
  AId.Location := 0;
  AId.IsBlock := False;
  AId.IsBufferBlock := False;
  AId.IsBuiltIn := False;
  AId.StructMemberTypeIds := nil;
  AId.StructMemberOffsets := nil;
  AId.StructMemberHasOffset := nil;
  AId.IsVariable := False;
  AId.VarTypeId := 0;
end;

function TSPIRVReflectionInfo.FindBinding(const ASetIndex, ABinding: Cardinal;
  out AFound: TSPIRVReflectedBinding): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(Bindings) do
    if (Bindings[I].SetIndex = ASetIndex) and (Bindings[I].Binding = ABinding) then
    begin
      AFound := Bindings[I];
      Exit(True);
    end;
  ClearSPIRVReflectedBinding(AFound);
  Result := False;
end;

function TSPIRVReflectionInfo.FindStageInput(const ALocation: Cardinal;
  out AFound: TSPIRVReflectedStageIO): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(StageIO) do
    if (not StageIO[I].IsOutput) and (StageIO[I].Location = ALocation) then
    begin
      AFound := StageIO[I];
      Exit(True);
    end;
  ClearSPIRVReflectedStageIO(AFound);
  Result := False;
end;

function TSPIRVReflectionInfo.FindStageOutput(const ALocation: Cardinal;
  out AFound: TSPIRVReflectedStageIO): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(StageIO) do
    if StageIO[I].IsOutput and (StageIO[I].Location = ALocation) then
    begin
      AFound := StageIO[I];
      Exit(True);
    end;
  ClearSPIRVReflectedStageIO(AFound);
  Result := False;
end;

function ReadSPIRVWord(const AWords: PUInt32; const AIndex: Cardinal;
  const AByteSwapped: Boolean): UInt32; inline;
begin
  Result := AWords[AIndex];
  if AByteSwapped then
    Result := SwapEndian(Result);
end;

function ReadSPIRVString(const AWords: PUInt32; const AStartWord, AEndWord: Cardinal;
  const AByteSwapped: Boolean): String;
var
  WIndex, ByteIdx: Cardinal;
  WordVal: UInt32;
  ChByte: Byte;
begin
  Result := '';
  WIndex := AStartWord;
  while WIndex < AEndWord do
  begin
    WordVal := ReadSPIRVWord(AWords, WIndex, AByteSwapped);
    Inc(WIndex);
    for ByteIdx := 0 to 3 do
    begin
      ChByte := Byte((WordVal shr (ByteIdx * 8)) and $FF);
      if ChByte = 0 then
        Exit;
      Result := Result + Chr(ChByte);
    end;
  end;
end;

function MapSPIRVExecutionModel(const AExecModel: Cardinal): TRHIShaderStage;
begin
  case AExecModel of
    SpvExecutionModelGeometry:         Result := ssGeometry;
    SpvExecutionModelFragment:         Result := ssFragment;
    SpvExecutionModelGLCompute:        Result := ssCompute;
    SpvExecutionModelTaskEXT:          Result := ssTask;
    SpvExecutionModelMeshEXT:          Result := ssMesh;
    SpvExecutionModelRayGenerationKHR: Result := ssRayGen;
    SpvExecutionModelIntersectionKHR:  Result := ssIntersection;
    SpvExecutionModelAnyHitKHR:        Result := ssAnyHit;
    SpvExecutionModelClosestHitKHR:    Result := ssClosestHit;
    SpvExecutionModelMissKHR:          Result := ssMiss;
    SpvExecutionModelCallableKHR:      Result := ssCallable;
  else
    Result := ssVertex;
  end;
end;

function ComputeSPIRVTypeByteSize(const AIds: array of TSPIRVIdInfo;
  const ATypeId: Cardinal; const ADepth: Integer = 0): Cardinal;
var
  ElemSize, ArrCount, MaxEnd, MemberOffset, MemberSize: Cardinal;
  M: Integer;
begin
  Result := 0;
  if (ADepth > 16) or (ATypeId = 0) or (ATypeId >= Cardinal(Length(AIds))) then
    Exit;

  case AIds[ATypeId].TypeKind of
    stkBool:
      Result := 4;
    stkInt, stkFloat:
      begin
        Result := AIds[ATypeId].BitWidth div 8;
        if Result = 0 then
          Result := 4;
      end;
    stkVector, stkMatrix:
      begin
        ElemSize := ComputeSPIRVTypeByteSize(AIds, AIds[ATypeId].ElementTypeId, ADepth + 1);
        Result := AIds[ATypeId].ComponentCount * ElemSize;
      end;
    stkArray:
      begin
        ElemSize := ComputeSPIRVTypeByteSize(AIds, AIds[ATypeId].ElementTypeId, ADepth + 1);
        ArrCount := 1;
        if (AIds[ATypeId].ArrayLengthId > 0) and
           (AIds[ATypeId].ArrayLengthId < Cardinal(Length(AIds))) and
           AIds[AIds[ATypeId].ArrayLengthId].HasConstValue and
           (AIds[AIds[ATypeId].ArrayLengthId].ConstValue > 0) then
          ArrCount := AIds[AIds[ATypeId].ArrayLengthId].ConstValue;
        Result := ArrCount * ElemSize;
      end;
    stkStruct:
      begin
        MaxEnd := 0;
        for M := 0 to High(AIds[ATypeId].StructMemberTypeIds) do
        begin
          MemberSize := ComputeSPIRVTypeByteSize(
            AIds, AIds[ATypeId].StructMemberTypeIds[M], ADepth + 1);
          if (M < Length(AIds[ATypeId].StructMemberHasOffset)) and
             AIds[ATypeId].StructMemberHasOffset[M] then
            MemberOffset := AIds[ATypeId].StructMemberOffsets[M]
          else
            MemberOffset := MaxEnd;
          if MemberOffset + MemberSize > MaxEnd then
            MaxEnd := MemberOffset + MemberSize;
        end;
        Result := MaxEnd;
      end;
  end;
end;

function ParseSPIRVHeader(const AWords: PUInt32; const ATotalWords: Cardinal;
  var AInfo: TSPIRVReflectionInfo; out AByteSwapped: Boolean): Boolean;
var
  Magic, VersionWord: Cardinal;
begin
  AByteSwapped := False;
  if ATotalWords < SPIRV_HEADER_WORD_COUNT then
    Exit(False);

  Magic := AWords[0];
  if Magic = SPIRV_MAGIC_NUMBER then
    AByteSwapped := False
  else if Magic = SPIRV_MAGIC_BYTESWAPPED then
    AByteSwapped := True
  else
    Exit(False);

  VersionWord := ReadSPIRVWord(AWords, 1, AByteSwapped);
  AInfo.ByteSwapped := AByteSwapped;
  AInfo.VersionMajor := Byte((VersionWord shr 16) and $FF);
  AInfo.VersionMinor := Byte((VersionWord shr 8) and $FF);
  AInfo.GeneratorMagic := ReadSPIRVWord(AWords, 2, AByteSwapped);
  AInfo.Bound := ReadSPIRVWord(AWords, 3, AByteSwapped);
  AInfo.Stage := ssVertex;
  AInfo.EntryPointName := 'main';
  Result := AInfo.Bound > 0;
end;

function TryReadBoundedId(const AWords: PUInt32; const AWordIdx, AMaxId: Cardinal;
  const AByteSwapped: Boolean; out AId: Cardinal): Boolean; inline;
begin
  AId := ReadSPIRVWord(AWords, AWordIdx, AByteSwapped);
  Result := AId < AMaxId;
end;

procedure DecodeSPIRVDecoration(const AWords: PUInt32;
  const APos, AWordCount, AMaxId: Cardinal;
  const AByteSwapped: Boolean; var AIds: TSPIRVIdInfoArray);
var
  TargetId, Deco: Cardinal;
begin
  if (AWordCount < 3) or (not TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, TargetId)) then
    Exit;
  Deco := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
  case Deco of
    SpvDecorationBlock:
      AIds[TargetId].IsBlock := True;
    SpvDecorationBufferBlock:
      AIds[TargetId].IsBufferBlock := True;
    SpvDecorationBuiltIn:
      AIds[TargetId].IsBuiltIn := True;
    SpvDecorationLocation:
      if AWordCount >= 4 then
      begin
        AIds[TargetId].HasLocation := True;
        AIds[TargetId].Location := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;
    SpvDecorationBinding:
      if AWordCount >= 4 then
      begin
        AIds[TargetId].HasBinding := True;
        AIds[TargetId].Binding := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;
    SpvDecorationDescriptorSet:
      if AWordCount >= 4 then
      begin
        AIds[TargetId].HasDescriptorSet := True;
        AIds[TargetId].DescriptorSet := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;
  end;
end;

procedure DecodeSPIRVMemberDecoration(const AWords: PUInt32;
  const APos, AWordCount, AMaxId: Cardinal;
  const AByteSwapped: Boolean; var AIds: TSPIRVIdInfoArray);
var
  TargetId, MemberIdx, Deco: Cardinal;
begin
  if (AWordCount < 4) or (not TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, TargetId)) then
    Exit;
  MemberIdx := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
  if MemberIdx >= 4096 then
    Exit;
  Deco := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
  if Deco = SpvDecorationBuiltIn then
    AIds[TargetId].IsBuiltIn := True
  else if (Deco = SpvDecorationOffset) and (AWordCount >= 5) then
  begin
    if MemberIdx >= Cardinal(Length(AIds[TargetId].StructMemberOffsets)) then
    begin
      SetLength(AIds[TargetId].StructMemberOffsets, MemberIdx + 1);
      SetLength(AIds[TargetId].StructMemberHasOffset, MemberIdx + 1);
    end;
    AIds[TargetId].StructMemberOffsets[MemberIdx] :=
      ReadSPIRVWord(AWords, APos + 4, AByteSwapped);
    AIds[TargetId].StructMemberHasOffset[MemberIdx] := True;
  end;
end;

procedure DecodeSPIRVInstruction(const AWords: PUInt32;
  const AOpcode, APos, AWordCount, AInstEnd, AMaxId: Cardinal;
  const AByteSwapped: Boolean;
  var AInfo: TSPIRVReflectionInfo; var AIds: TSPIRVIdInfoArray);
var
  ResId: Cardinal;
  I: Integer;
begin
  case AOpcode of
    SpvOpEntryPoint:
      if AWordCount >= 4 then
      begin
        AInfo.Stage := MapSPIRVExecutionModel(ReadSPIRVWord(AWords, APos + 1, AByteSwapped));
        AInfo.EntryPointName := ReadSPIRVString(AWords, APos + 3, AInstEnd, AByteSwapped);
      end;

    SpvOpName:
      if (AWordCount >= 3) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
        AIds[ResId].Name := ReadSPIRVString(AWords, APos + 2, AInstEnd, AByteSwapped);

    SpvOpDecorate:
      DecodeSPIRVDecoration(AWords, APos, AWordCount, AMaxId, AByteSwapped, AIds);

    SpvOpMemberDecorate:
      DecodeSPIRVMemberDecoration(AWords, APos, AWordCount, AMaxId, AByteSwapped, AIds);

    SpvOpTypeBool:
      if (AWordCount >= 2) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
        AIds[ResId].TypeKind := stkBool;

    SpvOpTypeInt:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkInt;
        AIds[ResId].BitWidth := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
      end;

    SpvOpTypeFloat:
      if (AWordCount >= 3) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkFloat;
        AIds[ResId].BitWidth := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
      end;

    SpvOpTypeVector, SpvOpTypeMatrix:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        if AOpcode = SpvOpTypeVector then
          AIds[ResId].TypeKind := stkVector
        else
          AIds[ResId].TypeKind := stkMatrix;
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
        AIds[ResId].ComponentCount := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;

    SpvOpTypeImage:
      if (AWordCount >= 8) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkImage;
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
        AIds[ResId].ImageDim := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
        AIds[ResId].ImageSampled := ReadSPIRVWord(AWords, APos + 7, AByteSwapped);
      end;

    SpvOpTypeSampler:
      if (AWordCount >= 2) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
        AIds[ResId].TypeKind := stkSampler;

    SpvOpTypeAccelerationStructureKHR:
      if (AWordCount >= 2) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
        AIds[ResId].TypeKind := stkAccelerationStructure;

    SpvOpTypeSampledImage:
      if (AWordCount >= 3) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkSampledImage;
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
      end;

    SpvOpTypeArray:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkArray;
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
        AIds[ResId].ArrayLengthId := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;

    SpvOpTypeRuntimeArray:
      if (AWordCount >= 3) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkRuntimeArray;
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
      end;

    SpvOpTypeStruct:
      if (AWordCount >= 2) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkStruct;
        SetLength(AIds[ResId].StructMemberTypeIds, AWordCount - 2);
        for I := 0 to Integer(AWordCount) - 3 do
          AIds[ResId].StructMemberTypeIds[I] :=
            ReadSPIRVWord(AWords, APos + 2 + Cardinal(I), AByteSwapped);
      end;

    SpvOpTypePointer:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 1, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].TypeKind := stkPointer;
        AIds[ResId].StorageClass := ReadSPIRVWord(AWords, APos + 2, AByteSwapped);
        AIds[ResId].ElementTypeId := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;

    SpvOpConstant:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 2, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].HasConstValue := True;
        AIds[ResId].ConstValue := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;

    SpvOpVariable:
      if (AWordCount >= 4) and TryReadBoundedId(AWords, APos + 2, AMaxId, AByteSwapped, ResId) then
      begin
        AIds[ResId].IsVariable := True;
        AIds[ResId].VarTypeId := ReadSPIRVWord(AWords, APos + 1, AByteSwapped);
        AIds[ResId].StorageClass := ReadSPIRVWord(AWords, APos + 3, AByteSwapped);
      end;
  end;
end;

function TryClassifySPIRVDescriptorType(const AVarStorageClass: Cardinal;
  const ABaseType: TSPIRVIdInfo; out ADescType: TRHIDescriptorType): Boolean;
begin
  Result := True;
  ADescType := dtUniformBuffer;
  case AVarStorageClass of
    SpvStorageClassStorageBuffer:
      ADescType := dtStorageBuffer;
    SpvStorageClassUniform:
      if ABaseType.IsBufferBlock then
        ADescType := dtStorageBuffer
      else
        ADescType := dtUniformBuffer;
    SpvStorageClassUniformConstant:
      case ABaseType.TypeKind of
        stkSampledImage:
          ADescType := dtCombinedImageSampler;
        stkSampler:
          ADescType := dtSampler;
        stkAccelerationStructure:
          ADescType := dtAccelerationStructure;
        stkImage:
          if ABaseType.ImageSampled = 2 then
            ADescType := dtStorageImage
          else
            ADescType := dtSampledImage;
      else
        Result := False;
      end;
  else
    Result := False;
  end;
end;

function ResolveReflectedName(const AVarInfo, ABaseTypeInfo: TSPIRVIdInfo): String; inline;
begin
  if AVarInfo.Name <> '' then
    Result := AVarInfo.Name
  else
    Result := ABaseTypeInfo.Name;
end;

procedure ResolveSPIRVVariable(const AIds: TSPIRVIdInfoArray;
  const AVarId: Integer; const AMaxId: Cardinal;
  var AInfo: TSPIRVReflectionInfo);
var
  VarStorageClass, PtrTypeId, PointeeId, BaseTypeId, DescCount: Cardinal;
  DescType: TRHIDescriptorType;
  NewBinding: TSPIRVReflectedBinding;
  NewIO: TSPIRVReflectedStageIO;
begin
  VarStorageClass := AIds[AVarId].StorageClass;
  PtrTypeId := AIds[AVarId].VarTypeId;
  if (PtrTypeId > 0) and (PtrTypeId < AMaxId) and (AIds[PtrTypeId].TypeKind = stkPointer) then
    PointeeId := AIds[PtrTypeId].ElementTypeId
  else
    PointeeId := PtrTypeId;

  if (PointeeId = 0) or (PointeeId >= AMaxId) then
    Exit;

  DescCount := 1;
  BaseTypeId := PointeeId;
  if AIds[PointeeId].TypeKind = stkArray then
  begin
    BaseTypeId := AIds[PointeeId].ElementTypeId;
    if (AIds[PointeeId].ArrayLengthId > 0) and
       (AIds[PointeeId].ArrayLengthId < AMaxId) and
       AIds[AIds[PointeeId].ArrayLengthId].HasConstValue then
      DescCount := AIds[AIds[PointeeId].ArrayLengthId].ConstValue;
  end else
  if AIds[PointeeId].TypeKind = stkRuntimeArray then
  begin
    BaseTypeId := AIds[PointeeId].ElementTypeId;
    DescCount := 0;
  end;

  if (BaseTypeId = 0) or (BaseTypeId >= AMaxId) then
    Exit;

  case VarStorageClass of
    SpvStorageClassPushConstant:
      begin
        AInfo.HasPushConstants := True;
        AInfo.PushConstantOffset := 0;
        AInfo.PushConstantSize := ComputeSPIRVTypeByteSize(AIds, BaseTypeId);
        AInfo.PushConstantName := ResolveReflectedName(AIds[AVarId], AIds[BaseTypeId]);
      end;

    SpvStorageClassUniform,
    SpvStorageClassStorageBuffer,
    SpvStorageClassUniformConstant:
      if (AIds[AVarId].HasBinding or AIds[AVarId].HasDescriptorSet) and
         TryClassifySPIRVDescriptorType(VarStorageClass, AIds[BaseTypeId], DescType) then
      begin
        ClearSPIRVReflectedBinding(NewBinding);
        if AIds[AVarId].HasDescriptorSet then
          NewBinding.SetIndex := AIds[AVarId].DescriptorSet;
        NewBinding.Binding := AIds[AVarId].Binding;
        NewBinding.DescriptorType := DescType;
        NewBinding.Count := DescCount;
        if DescType in [dtUniformBuffer, dtStorageBuffer] then
          NewBinding.BlockSize := ComputeSPIRVTypeByteSize(AIds, BaseTypeId);
        NewBinding.Name := ResolveReflectedName(AIds[AVarId], AIds[BaseTypeId]);

        SetLength(AInfo.Bindings, Length(AInfo.Bindings) + 1);
        AInfo.Bindings[High(AInfo.Bindings)] := NewBinding;
      end;

    SpvStorageClassInput,
    SpvStorageClassOutput:
      if AIds[AVarId].HasLocation and (not AIds[AVarId].IsBuiltIn) and
         (not AIds[BaseTypeId].IsBuiltIn) then
      begin
        ClearSPIRVReflectedStageIO(NewIO);
        NewIO.Location := AIds[AVarId].Location;
        NewIO.IsOutput := VarStorageClass = SpvStorageClassOutput;
        if AIds[BaseTypeId].TypeKind in [stkVector, stkMatrix] then
          NewIO.ComponentCount := AIds[BaseTypeId].ComponentCount
        else
          NewIO.ComponentCount := 1;
        NewIO.Name := AIds[AVarId].Name;

        SetLength(AInfo.StageIO, Length(AInfo.StageIO) + 1);
        AInfo.StageIO[High(AInfo.StageIO)] := NewIO;
      end;
  end;
end;

procedure SortSPIRVBindingsAndStageIO(var AInfo: TSPIRVReflectionInfo);
var
  I, J: Integer;
  TempBinding: TSPIRVReflectedBinding;
  TempIO: TSPIRVReflectedStageIO;
begin
  { Deterministic sort of Bindings by (SetIndex, Binding) }
  for I := 0 to High(AInfo.Bindings) - 1 do
    for J := I + 1 to High(AInfo.Bindings) do
      if (AInfo.Bindings[J].SetIndex < AInfo.Bindings[I].SetIndex) or
         ((AInfo.Bindings[J].SetIndex = AInfo.Bindings[I].SetIndex) and
          (AInfo.Bindings[J].Binding < AInfo.Bindings[I].Binding)) then
      begin
        TempBinding := AInfo.Bindings[I];
        AInfo.Bindings[I] := AInfo.Bindings[J];
        AInfo.Bindings[J] := TempBinding;
      end;

  { Deterministic sort of StageIO by (IsOutput, Location) }
  for I := 0 to High(AInfo.StageIO) - 1 do
    for J := I + 1 to High(AInfo.StageIO) do
      if (Ord(AInfo.StageIO[J].IsOutput) < Ord(AInfo.StageIO[I].IsOutput)) or
         ((AInfo.StageIO[J].IsOutput = AInfo.StageIO[I].IsOutput) and
          (AInfo.StageIO[J].Location < AInfo.StageIO[I].Location)) then
      begin
        TempIO := AInfo.StageIO[I];
        AInfo.StageIO[I] := AInfo.StageIO[J];
        AInfo.StageIO[J] := TempIO;
      end;
end;

function InspectSPIRVBytecode(const AData: Pointer; const ASizeInBytes: PtrUInt;
  out AInfo: TSPIRVReflectionInfo): Boolean;
var
  Words: PUInt32;
  TotalWords, Pos, Word0, WordCount, Opcode, InstEnd, MaxId: Cardinal;
  ByteSwapped: Boolean;
  Ids: TSPIRVIdInfoArray;
  I: Integer;
begin
  ClearSPIRVReflectionInfo(AInfo);
  if (AData = nil) or (ASizeInBytes < 20) or ((ASizeInBytes mod 4) <> 0) then
    Exit(False);

  Words := PUInt32(AData);
  TotalWords := ASizeInBytes div 4;
  if not ParseSPIRVHeader(Words, TotalWords, AInfo, ByteSwapped) then
    Exit(False);

  MaxId := AInfo.Bound;
  if MaxId > SPIRV_MAX_TRACKED_IDS then
    MaxId := SPIRV_MAX_TRACKED_IDS;
  SetLength(Ids, MaxId);
  for I := 0 to Integer(MaxId) - 1 do
    ClearSPIRVIdInfo(Ids[I]);

  Pos := SPIRV_HEADER_WORD_COUNT;
  while Pos < TotalWords do
  begin
    Word0 := ReadSPIRVWord(Words, Pos, ByteSwapped);
    WordCount := Word0 shr 16;
    Opcode := Word0 and $FFFF;
    if (WordCount = 0) or (Pos + WordCount > TotalWords) then
      Exit(False);
    InstEnd := Pos + WordCount;
    DecodeSPIRVInstruction(Words, Opcode, Pos, WordCount, InstEnd, MaxId, ByteSwapped, AInfo, Ids);
    Pos := InstEnd;
  end;

  for I := 1 to Integer(MaxId) - 1 do
    if Ids[I].IsVariable then
      ResolveSPIRVVariable(Ids, I, MaxId, AInfo);

  SortSPIRVBindingsAndStageIO(AInfo);
  AInfo.IsValid := True;
  Result := True;
end;

function InspectSPIRVBytecode(const ABytecode: TSPIRVBytecode;
  out AInfo: TSPIRVReflectionInfo): Boolean;
begin
  if Length(ABytecode) = 0 then
  begin
    ClearSPIRVReflectionInfo(AInfo);
    Exit(False);
  end;
  Result := InspectSPIRVBytecode(@ABytecode[0], Length(ABytecode), AInfo);
end;

function DescriptorTypesCompatible(const ASPIRVType, ALayoutType: TRHIDescriptorType): Boolean;
begin
  Result := (ASPIRVType = ALayoutType) or
    ((ASPIRVType = dtUniformBuffer) and (ALayoutType = dtUniformBufferDynamic));
end;

function ValidateSPIRVDescriptorBindings(const AInfo: TSPIRVReflectionInfo;
  const ASetIndex: Cardinal;
  const AExpectedBindings: array of TRHIDescriptorBindingDesc;
  out ADiagnosticMessage: String): Boolean;
var
  I, J: Integer;
  ReflBind: TSPIRVReflectedBinding;
  FoundInLayout: Boolean;
begin
  ADiagnosticMessage := '';
  if not AInfo.IsValid then
  begin
    ADiagnosticMessage := 'SPIR-V reflection info is invalid (corrupted or empty SPIR-V binary).';
    Exit(False);
  end;

  for I := 0 to High(AInfo.Bindings) do
  begin
    ReflBind := AInfo.Bindings[I];
    if ReflBind.SetIndex <> ASetIndex then
      Continue;

    FoundInLayout := False;
    for J := 0 to High(AExpectedBindings) do
      if AExpectedBindings[J].Binding = ReflBind.Binding then
      begin
        FoundInLayout := True;
        if not DescriptorTypesCompatible(ReflBind.DescriptorType, AExpectedBindings[J].DescriptorType) then
        begin
          ADiagnosticMessage := Format(
            'SPIR-V descriptor type mismatch at set=%d, binding=%d ("%s"): shader expects Ord(TRHIDescriptorType)=%d, layout provides Ord(TRHIDescriptorType)=%d.',
            [ASetIndex, ReflBind.Binding, ReflBind.Name,
             Ord(ReflBind.DescriptorType), Ord(AExpectedBindings[J].DescriptorType)]);
          Exit(False);
        end;
        if not (AInfo.Stage in AExpectedBindings[J].StageFlags) then
        begin
          ADiagnosticMessage := Format(
            'SPIR-V stage visibility mismatch at set=%d, binding=%d ("%s"): layout StageFlags excludes shader stage Ord(TRHIShaderStage)=%d.',
            [ASetIndex, ReflBind.Binding, ReflBind.Name, Ord(AInfo.Stage)]);
          Exit(False);
        end;
        if (ReflBind.Count > 0) and (AExpectedBindings[J].Count < ReflBind.Count) then
        begin
          ADiagnosticMessage := Format(
            'SPIR-V descriptor count mismatch at set=%d, binding=%d ("%s"): shader requires array count %d, layout provides %d.',
            [ASetIndex, ReflBind.Binding, ReflBind.Name,
             ReflBind.Count, AExpectedBindings[J].Count]);
          Exit(False);
        end;
        Break;
      end;

    if not FoundInLayout then
    begin
      ADiagnosticMessage := Format(
        'SPIR-V shader references undeclared descriptor at set=%d, binding=%d ("%s") not present in RHI descriptor set layout.',
        [ASetIndex, ReflBind.Binding, ReflBind.Name]);
      Exit(False);
    end;
  end;

  Result := True;
end;

end.
