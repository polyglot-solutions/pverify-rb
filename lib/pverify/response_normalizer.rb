# frozen_string_literal: true

module PVerify
  # Normalizes pVerify response payloads to consistent camelCase string keys.
  #
  # pVerify is inconsistent: successful responses use PascalCase
  # (+RequestID+, +APIResponseCode+) while error responses use camelCase
  # (+requestID+, +apiResponseCode+). This walks a parsed response and
  # camelizes every key, recursing through nested hashes and arrays so
  # callers can always read the same casing.
  module ResponseNormalizer
    module_function

    # @param obj [Hash, Array, Object] a parsed JSON value
    # @return [Hash, Array, Object] the same shape with camelCased keys
    def call(obj)
      case obj
      when Hash
        obj.each_with_object({}) { |(key, value), out| out[camelize_key(key)] = call(value) }
      when Array
        obj.map { |element| call(element) }
      else
        obj
      end
    end

    # Lowercase the leading run of capitals. If that run is immediately
    # followed by a lowercase letter, the final capital starts the next word
    # and is preserved (so +APIResponseCode+ becomes +apiResponseCode+, not
    # +aPIResponseCode+).
    def camelize_key(key)
      str = key.to_s
      run = str[/\A[A-Z]+/]
      return str if run.nil? # already starts lowercase / non-letter

      rest = str[run.length..]
      if run.length == 1 || rest.empty? || rest[0] !~ /[a-z]/
        run.downcase + rest
      else
        run[0...-1].downcase + run[-1] + rest
      end
    end
  end
end
