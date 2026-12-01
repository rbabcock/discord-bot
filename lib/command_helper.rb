# frozen_string_literal: true

module CommandHelper # rubocop:disable Style/Documentation
  SERVER_IDS = ENV.fetch('DISCORD_SERVER_IDS', '').split(',').map(&:strip).reject(&:empty?)
  REGISTER = ENV.fetch('REGISTER_COMMANDS', false) == true

  def self.register(bot, name, discription, &block)
    return unless REGISTER

    if SERVER_IDS.empty?
      bot.register_application_command(name, discription, &block)
    else
      SERVER_IDS.each do |id|
        bot.register_application_command(name, discription, server_id: id, &block)
      end
    end
  end
end
