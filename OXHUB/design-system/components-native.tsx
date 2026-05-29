// OX Design System — Componentes base para React Native
// Copiar para src/components/ui/ de cada app Expo
// Dependências: expo, lucide-react-native

import {
  TouchableOpacity,
  Text,
  View,
  TextInput,
  ActivityIndicator,
  StyleSheet,
  useColorScheme,
  type ViewStyle,
  type TextStyle,
} from 'react-native'
import { Colors, Radius, Spacing, Typography, CONTROL_HEIGHT } from '../design-system/colors'

// ─── HOOK: tokens adaptativos por modo ─────────────────────────────────────

export function useOxColors() {
  const scheme = useColorScheme()
  return scheme === 'dark' ? Colors.dark : Colors.light
}

// ─── BUTTON ────────────────────────────────────────────────────────────────

type ButtonVariant = 'primary' | 'secondary' | 'danger'

interface OxButtonProps {
  label:       string
  onPress:     () => void
  variant?:    ButtonVariant
  loading?:    boolean
  disabled?:   boolean
  fullWidth?:  boolean
  icon?:       React.ReactNode
}

export function OxButton({
  label,
  onPress,
  variant  = 'primary',
  loading  = false,
  disabled = false,
  fullWidth = true,
  icon,
}: OxButtonProps) {
  const c = useOxColors()
  const isDisabled = disabled || loading

  const containerStyle: ViewStyle = {
    height:         CONTROL_HEIGHT,
    borderRadius:   Radius.md,
    alignItems:     'center',
    justifyContent: 'center',
    flexDirection:  'row',
    gap:            8,
    opacity:        isDisabled ? 0.45 : 1,
    width:          fullWidth ? '100%' : undefined,
    paddingHorizontal: 24,
    ...(variant === 'primary' && {
      backgroundColor: Colors.primary,
      shadowColor:     '#0F4C81',
      shadowOffset:    { width: 0, height: 4 },
      shadowOpacity:   isDisabled ? 0 : 0.16,
      shadowRadius:    16,
      elevation:       isDisabled ? 0 : 4,
    }),
    ...(variant === 'secondary' && {
      backgroundColor: 'transparent',
      borderWidth:     1.5,
      borderColor:     Colors.primary,
    }),
    ...(variant === 'danger' && {
      backgroundColor: 'transparent',
      borderWidth:     1.5,
      borderColor:     Colors.error,
    }),
  }

  const textColor =
    variant === 'primary'   ? '#FFFFFF'       :
    variant === 'secondary' ? Colors.primary  :
    Colors.error

  return (
    <TouchableOpacity
      onPress={onPress}
      disabled={isDisabled}
      activeOpacity={0.8}
      style={containerStyle}
    >
      {loading
        ? <ActivityIndicator size="small" color={textColor} />
        : <>
            {icon}
            <Text style={{ ...Typography.h4, color: textColor, fontFamily: Typography.fontFamily }}>
              {label}
            </Text>
          </>
      }
    </TouchableOpacity>
  )
}

// ─── INPUT ─────────────────────────────────────────────────────────────────

interface OxInputProps {
  label?:       string
  placeholder?: string
  value?:       string
  onChangeText?:(text: string) => void
  secureText?:  boolean
  error?:       string
  multiline?:   boolean
  disabled?:    boolean
}

export function OxInput({
  label,
  placeholder,
  value,
  onChangeText,
  secureText = false,
  error,
  multiline  = false,
  disabled   = false,
}: OxInputProps) {
  const c = useOxColors()

  return (
    <View style={{ gap: 6 }}>
      {label && (
        <Text style={{
          ...Typography.caption,
          color:      c.textSec,
          fontFamily: Typography.fontFamily,
        }}>
          {label}
        </Text>
      )}
      <TextInput
        value={value}
        onChangeText={onChangeText}
        placeholder={placeholder}
        placeholderTextColor={c.textDis}
        secureTextEntry={secureText}
        multiline={multiline}
        editable={!disabled}
        style={{
          height:          multiline ? undefined : CONTROL_HEIGHT,
          minHeight:       multiline ? 100 : undefined,
          borderRadius:    Radius.md,
          backgroundColor: c.surface2,
          paddingHorizontal: Spacing[4],
          paddingVertical:   Spacing[4],
          ...Typography.body,
          color:           c.text,
          fontFamily:      Typography.fontFamily,
          borderWidth:     error ? 1.5 : 1,
          borderColor:     error ? Colors.error : c.surface3,
        }}
      />
      {error && (
        <Text style={{ ...Typography.caption, color: Colors.error, fontFamily: Typography.fontFamily }}>
          {error}
        </Text>
      )}
    </View>
  )
}

// ─── CARD ──────────────────────────────────────────────────────────────────

interface OxCardProps {
  children:    React.ReactNode
  style?:      ViewStyle
  padding?:    number
}

export function OxCard({ children, style, padding = Spacing[4] }: OxCardProps) {
  const c = useOxColors()

  return (
    <View style={[{
      backgroundColor: c.surface,
      borderRadius:    Radius.lg,
      padding,
      borderWidth:     1,
      borderColor:     c.surface3,
    }, style]}>
      {children}
    </View>
  )
}

// ─── BADGE ─────────────────────────────────────────────────────────────────

type BadgeVariant = 'primary' | 'success' | 'warning' | 'error' | 'info' | 'neutral'

interface OxBadgeProps {
  label:    string
  variant?: BadgeVariant
}

const badgeMap: Record<BadgeVariant, { bg: string; text: string }> = {
  primary: { bg: Colors.primaryLight,      text: Colors.primaryDark },
  success: { bg: Colors.successLight,      text: Colors.success },
  warning: { bg: Colors.warningLight,      text: Colors.warning },
  error:   { bg: Colors.errorLight,        text: Colors.error },
  info:    { bg: Colors.infoLight,         text: Colors.info },
  neutral: { bg: Colors.light.surface2,    text: Colors.light.textSec },
}

export function OxBadge({ label, variant = 'neutral' }: OxBadgeProps) {
  const { bg, text } = badgeMap[variant]

  return (
    <View style={{
      backgroundColor:   bg,
      borderRadius:      Radius.full,
      paddingHorizontal: 12,
      paddingVertical:   4,
      alignSelf:         'flex-start',
    }}>
      <Text style={{ ...Typography.caption, color: text, fontFamily: Typography.fontFamily }}>
        {label}
      </Text>
    </View>
  )
}

// ─── SECTION LABEL ─────────────────────────────────────────────────────────

export function OxSectionLabel({ label }: { label: string }) {
  return (
    <Text style={{
      ...Typography.overline,
      color:      Colors.primary,
      fontFamily: Typography.fontFamily,
      textTransform: 'uppercase',
    }}>
      {label}
    </Text>
  )
}

// ─── DIVIDER ───────────────────────────────────────────────────────────────

export function OxDivider() {
  const c = useOxColors()
  return <View style={{ height: 1, backgroundColor: c.divider }} />
}
