-- Make a Bluetooth audio output the default as soon as it connects.
--
-- WirePlumber keeps the output the user last picked, even when a higher-priority
-- device appears, so a speaker or headphones that connect later stay silent until
-- chosen by hand. Picking the new device here is what PulseAudio's
-- module-switch-on-connect used to do. Installed by 00-base.sh.

log = Log.open_topic ("s-bluetooth-switch-on-connect")

SimpleEventHook {
  name = "custom/bluetooth-switch-on-connect",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "session-item-added" },
      Constraint { "event.session-item.interface", "=", "linkable" },
      Constraint { "media.class", "=", "Audio/Sink" },
    },
  },
  execute = function (event)
    local node = event:get_subject ():get_associated_proxy ("node")
    local name = node and node.properties ["node.name"]
    -- bluez_output.<MAC> on PipeWire 1.6+, bluez_output.<MAC>.<profile> before
    if not name or not name:find ("^bluez_output%.") then
      return
    end

    local metadata = event:get_source ():call ("get-object-manager", "metadata"):lookup {
      Constraint { "metadata.name", "=", "default" },
    }
    if not metadata then
      return
    end

    log:info ("Bluetooth output connected, making it the default: " .. name)
    metadata:set (0, "default.configured.audio.sink", "Spa:String:JSON",
                  Json.Object { ["name"] = name }:to_string ())
  end
}:register ()
